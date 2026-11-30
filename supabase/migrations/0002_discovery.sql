-- AID Play — descoberta e moderação automática (Fase 6 / ADR-004, ADR-007)
--
-- Idempotente: funções são DROP + CREATE, triggers usam DROP TRIGGER IF EXISTS.
-- Pode ser reaplicado sem perda de dados.
-- Nenhuma chave privilegiada é usada aqui: as funções SECURITY DEFINER
-- executam com o papel do dono da migração (postgres), sem service_role no app.

-- ---------------------------------------------------------------------------
-- 1. RPCs de rankings agregados (ADR-007)
-- ---------------------------------------------------------------------------
-- Somente contagens/médias por canal são retornadas: nenhum user_id, e-mail ou
-- histórico individual cruza a fronteira do banco (sem PII).
-- SECURITY DEFINER é necessário para ler watch_history/ratings protegidos por
-- RLS e devolver apenas o agregado público.

-- A assinatura de uma função são apenas nome + tipos dos parâmetros de entrada;
-- parâmetros OUT (RETURNS TABLE) e DEFAULT não entram no DROP.
DROP FUNCTION IF EXISTS public.get_popular_channels();
DROP FUNCTION IF EXISTS public.get_popular_channels(integer);

CREATE FUNCTION public.get_popular_channels(p_limit integer DEFAULT 20)
RETURNS TABLE (channel_id text, plays bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT wh.channel_id::text AS channel_id,
           count(*)::bigint    AS plays
      FROM public.watch_history wh
     GROUP BY wh.channel_id
     ORDER BY count(*) DESC
     LIMIT least(greatest(p_limit, 1), 100);
$$;

REVOKE ALL ON FUNCTION public.get_popular_channels(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_popular_channels(integer) TO anon, authenticated;

DROP FUNCTION IF EXISTS public.get_top_rated_channels();
DROP FUNCTION IF EXISTS public.get_top_rated_channels(integer);

CREATE FUNCTION public.get_top_rated_channels(p_limit integer DEFAULT 20)
RETURNS TABLE (channel_id text, average numeric, ratings_count bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT r.channel_id::text  AS channel_id,
           avg(r.score)::numeric AS average,
           count(*)::bigint      AS ratings_count
      FROM public.ratings r
     GROUP BY r.channel_id
    HAVING count(*) >= 1
     ORDER BY avg(r.score) DESC, count(*) DESC
     LIMIT least(greatest(p_limit, 1), 100);
$$;

-- Listas públicas precisam de SELECT anônimo; a RLS filtra as privadas.
GRANT SELECT ON public.playlists TO anon, authenticated;

REVOKE ALL ON FUNCTION public.get_top_rated_channels(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_top_rated_channels(integer) TO anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. Moderação automática (ADR-004)
-- ---------------------------------------------------------------------------
-- Regra: 3+ denúncias ABERTAS para o mesmo comentário ocultam o comentário.
-- A ocultação só acontece se ele ainda estiver 'visible'; isso evita logs
-- duplicados quando chegam a 4ª, 5ª... denúncias. A reversão é manual, feita
-- por admin via set_comment_status() abaixo.

CREATE OR REPLACE FUNCTION public.auto_hide_comment_after_reports()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_open_reports bigint;
    v_comment_id   uuid;
BEGIN
    IF NEW.target_type IS DISTINCT FROM 'comment' THEN
        RETURN NULL;
    END IF;

    SELECT count(*)
      INTO v_open_reports
      FROM public.reports
     WHERE target_type = 'comment'
       AND target_id = NEW.target_id
       AND status = 'open';

    IF v_open_reports < 3 THEN
        RETURN NULL;
    END IF;

    -- reports.target_id é text e pode conter lixo: não deixe um cast inválido
    -- abortar o INSERT da denúncia.
    BEGIN
        v_comment_id := NEW.target_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RETURN NULL;
    END;

    UPDATE public.comments c
       SET status = 'hidden',
           updated_at = now()
     WHERE c.id = v_comment_id
       AND c.status = 'visible';

    IF FOUND THEN
        INSERT INTO public.moderation_log
            (admin_id, target_type, target_id, action, created_at)
        VALUES
            (NULL, 'comment', NEW.target_id, 'auto_hide_after_3_reports', now());
    END IF;

    RETURN NULL;
END;
$$;

REVOKE ALL ON FUNCTION public.auto_hide_comment_after_reports() FROM PUBLIC;

DROP TRIGGER IF EXISTS auto_hide_comment_after_reports ON public.reports;
CREATE TRIGGER auto_hide_comment_after_reports
    AFTER INSERT ON public.reports
    FOR EACH ROW
    EXECUTE FUNCTION public.auto_hide_comment_after_reports();

-- Reversão/ajuste manual: apenas admins. A checagem é explícita porque a
-- função é SECURITY DEFINER e, portanto, não depende das policies de RLS.
DROP FUNCTION IF EXISTS public.set_comment_status(uuid, text);

CREATE FUNCTION public.set_comment_status(p_comment_id uuid, p_status text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'somente administradores podem alterar o status de comentarios'
            USING ERRCODE = '42501';
    END IF;

    IF p_status IS NULL OR p_status NOT IN ('visible', 'hidden', 'removed') THEN
        RAISE EXCEPTION 'status invalido: %', p_status
            USING ERRCODE = '22023';
    END IF;

    UPDATE public.comments c
       SET status = p_status,
           updated_at = now()
     WHERE c.id = p_comment_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'comentario nao encontrado: %', p_comment_id
            USING ERRCODE = 'P0002';
    END IF;

    INSERT INTO public.moderation_log
        (admin_id, target_type, target_id, action, created_at)
    VALUES
        (auth.uid(), 'comment', p_comment_id::text, 'manual_' || p_status, now());
END;
$$;

REVOKE ALL ON FUNCTION public.set_comment_status(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.set_comment_status(uuid, text) TO authenticated;
