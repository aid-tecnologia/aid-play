-- AID Play — schema inicial do Supabase (Fase 5 / ADR-003, ADR-004, ADR-007)
--
-- Idempotente: todas as tabelas, índices, policies e triggers usam
-- IF NOT EXISTS / IF EXISTS. Pode ser reaplicado sem perda de dados.
-- Nenhuma chave privilegiada é usada aqui: a moderação via service_role
-- acontece em Edge Functions (fora do aplicativo Flutter).

-- ---------------------------------------------------------------------------
-- 1. Tabelas
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.profiles (
    id          uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
    username    text NOT NULL UNIQUE,
    display_name text,
    avatar_url  text,
    role        text NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.favorites (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    channel_id text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, channel_id)
);

CREATE TABLE IF NOT EXISTS public.ratings (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    channel_id text NOT NULL,
    score      integer NOT NULL CHECK (score BETWEEN 1 AND 5),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, channel_id)
);

CREATE TABLE IF NOT EXISTS public.comments (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    channel_id text NOT NULL,
    content    text NOT NULL,
    status     text NOT NULL DEFAULT 'visible' CHECK (status IN ('visible', 'hidden', 'removed')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.watch_history (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    channel_id text NOT NULL,
    watched_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.playlists (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    name       text NOT NULL,
    visibility text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private', 'public')),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.playlist_channels (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    playlist_id uuid NOT NULL REFERENCES public.playlists (id) ON DELETE CASCADE,
    channel_id  text NOT NULL,
    position    integer NOT NULL DEFAULT 0,
    UNIQUE (playlist_id, channel_id)
);

CREATE TABLE IF NOT EXISTS public.reports (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
    target_type text NOT NULL,
    target_id   text NOT NULL,
    reason      text,
    description text,
    status      text NOT NULL DEFAULT 'open',
    created_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, target_type, target_id)
);

CREATE TABLE IF NOT EXISTS public.moderation_log (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    admin_id    uuid,
    target_type text NOT NULL,
    target_id   text NOT NULL,
    action      text NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- 2. Índices de consulta (user_id, channel_id, watched_at, status, playlist_id)
-- ---------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS favorites_user_id_idx ON public.favorites (user_id);
CREATE INDEX IF NOT EXISTS favorites_channel_id_idx ON public.favorites (channel_id);

CREATE INDEX IF NOT EXISTS ratings_user_id_idx ON public.ratings (user_id);
CREATE INDEX IF NOT EXISTS ratings_channel_id_idx ON public.ratings (channel_id);

CREATE INDEX IF NOT EXISTS comments_user_id_idx ON public.comments (user_id);
CREATE INDEX IF NOT EXISTS comments_channel_id_idx ON public.comments (channel_id);
CREATE INDEX IF NOT EXISTS comments_status_idx ON public.comments (status);

CREATE INDEX IF NOT EXISTS watch_history_user_id_idx ON public.watch_history (user_id);
CREATE INDEX IF NOT EXISTS watch_history_channel_id_idx ON public.watch_history (channel_id);
CREATE INDEX IF NOT EXISTS watch_history_watched_at_idx ON public.watch_history (watched_at DESC);

CREATE INDEX IF NOT EXISTS playlists_user_id_idx ON public.playlists (user_id);

CREATE INDEX IF NOT EXISTS playlist_channels_playlist_id_idx ON public.playlist_channels (playlist_id);
CREATE INDEX IF NOT EXISTS playlist_channels_channel_id_idx ON public.playlist_channels (channel_id);

CREATE INDEX IF NOT EXISTS reports_user_id_idx ON public.reports (user_id);
CREATE INDEX IF NOT EXISTS reports_status_idx ON public.reports (status);

CREATE INDEX IF NOT EXISTS moderation_log_admin_id_idx ON public.moderation_log (admin_id);

-- ---------------------------------------------------------------------------
-- 3. Funções auxiliares
-- ---------------------------------------------------------------------------

-- Verificação de administrador usada pelas policies. SECURITY DEFINER evita
-- recursão de RLS e garante que o cliente não consiga forjar o papel.
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND role = 'admin'
    );
$$;

-- Cria o perfil automaticamente no cadastro (ADR-004: `role` só é alterado
-- no Dashboard/Edge Function, nunca pelo aplicativo).
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_username     text;
    v_display_name text;
BEGIN
    v_username := coalesce(
        nullif(btrim(NEW.raw_user_meta_data ->> 'username'), ''),
        nullif(btrim(NEW.raw_user_meta_data ->> 'user_name'), ''),
        nullif(split_part(coalesce(NEW.email, ''), '@', 1), ''),
        'user'
    );

    -- `username` é UNIQUE: evita colisão de metadados repetidos.
    IF EXISTS (SELECT 1 FROM public.profiles WHERE username = v_username) THEN
        v_username := left(v_username, 120) || '-' || replace(NEW.id::text, '-', '');
    END IF;

    v_display_name := coalesce(
        nullif(btrim(NEW.raw_user_meta_data ->> 'display_name'), ''),
        nullif(btrim(NEW.raw_user_meta_data ->> 'full_name'), ''),
        nullif(btrim(NEW.raw_user_meta_data ->> 'name'), ''),
        v_username
    );

    INSERT INTO public.profiles (id, username, display_name)
    VALUES (NEW.id, v_username, v_display_name)
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$;

-- Impede escalada de privilégio via UPDATE do próprio perfil: id, role e
-- created_at são imutáveis para clientes (postgres/service_role podem).
CREATE OR REPLACE FUNCTION public.guard_profile_fields()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
    IF NEW.id IS DISTINCT FROM OLD.id
       OR NEW.role IS DISTINCT FROM OLD.role
       OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
        IF current_user NOT IN ('postgres', 'supabase_auth_admin', 'service_role') THEN
            RAISE EXCEPTION 'id, role e created_at de profiles sao imutaveis para o cliente'
                USING ERRCODE = '42501';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. Triggers
-- ---------------------------------------------------------------------------

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

DROP TRIGGER IF EXISTS guard_profile_fields ON public.profiles;
CREATE TRIGGER guard_profile_fields
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.guard_profile_fields();

-- ---------------------------------------------------------------------------
-- 5. Row Level Security — habilitar em todas as tabelas
-- ---------------------------------------------------------------------------

ALTER TABLE public.profiles          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ratings           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.watch_history     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.playlists         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.playlist_channels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_log    ENABLE ROW LEVEL SECURITY;

-- ---------------------------------------------------------------------------
-- 6. Policies (DROP antes de CREATE para manter a migração idempotente)
-- ---------------------------------------------------------------------------

-- profiles: leitura pública; escrita apenas no próprio id.
-- Sem policy de INSERT: perfis são criados somente pelo trigger.
DROP POLICY IF EXISTS profiles_select_public ON public.profiles;
CREATE POLICY profiles_select_public ON public.profiles
    FOR SELECT
    USING (true);

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own ON public.profiles
    FOR UPDATE TO authenticated
    USING (id = auth.uid())
    WITH CHECK (id = auth.uid());

DROP POLICY IF EXISTS profiles_delete_own ON public.profiles;
CREATE POLICY profiles_delete_own ON public.profiles
    FOR DELETE TO authenticated
    USING (id = auth.uid());

-- Dados privados do usuário: somente o dono.
DROP POLICY IF EXISTS favorites_owner_all ON public.favorites;
CREATE POLICY favorites_owner_all ON public.favorites
    FOR ALL TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- Notas são dados públicos agregados (ADR-007): leitura aberta para média e contagem.
DROP POLICY IF EXISTS ratings_public_read ON public.ratings;
CREATE POLICY ratings_public_read ON public.ratings
    FOR SELECT TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS ratings_owner_all ON public.ratings;
CREATE POLICY ratings_owner_all ON public.ratings
    FOR ALL TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS watch_history_owner_all ON public.watch_history;
CREATE POLICY watch_history_owner_all ON public.watch_history
    FOR ALL TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS playlists_owner_all ON public.playlists;
CREATE POLICY playlists_owner_all ON public.playlists
    FOR ALL TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS playlist_channels_owner_all ON public.playlist_channels;
CREATE POLICY playlist_channels_owner_all ON public.playlist_channels
    FOR ALL TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.playlists p
            WHERE p.id = playlist_id
              AND p.user_id = auth.uid()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.playlists p
            WHERE p.id = playlist_id
              AND p.user_id = auth.uid()
        )
    );

-- Comentários: público vê 'visible'; autor gerencia os próprios; admin tudo.
DROP POLICY IF EXISTS comments_select_visible ON public.comments;
CREATE POLICY comments_select_visible ON public.comments
    FOR SELECT TO anon, authenticated
    USING (status = 'visible');

DROP POLICY IF EXISTS comments_select_own ON public.comments;
CREATE POLICY comments_select_own ON public.comments
    FOR SELECT TO authenticated
    USING (user_id = auth.uid());

DROP POLICY IF EXISTS comments_insert_own ON public.comments;
CREATE POLICY comments_insert_own ON public.comments
    FOR INSERT TO authenticated
    WITH CHECK (user_id = auth.uid() AND status = 'visible');

DROP POLICY IF EXISTS comments_update_own ON public.comments;
CREATE POLICY comments_update_own ON public.comments
    FOR UPDATE TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS comments_delete_own ON public.comments;
CREATE POLICY comments_delete_own ON public.comments
    FOR DELETE TO authenticated
    USING (user_id = auth.uid());

DROP POLICY IF EXISTS comments_admin_all ON public.comments;
CREATE POLICY comments_admin_all ON public.comments
    FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- Denúncias: qualquer autenticado pode abrir; leitura/atualização restrita.
DROP POLICY IF EXISTS reports_insert_auth ON public.reports;
CREATE POLICY reports_insert_auth ON public.reports
    FOR INSERT TO authenticated
    WITH CHECK (user_id = auth.uid() AND status = 'open');

DROP POLICY IF EXISTS reports_select_own_or_admin ON public.reports;
CREATE POLICY reports_select_own_or_admin ON public.reports
    FOR SELECT TO authenticated
    USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS reports_update_own_or_admin ON public.reports;
CREATE POLICY reports_update_own_or_admin ON public.reports
    FOR UPDATE TO authenticated
    USING (user_id = auth.uid() OR public.is_admin())
    WITH CHECK (user_id = auth.uid() OR public.is_admin());

-- Log de moderação: somente administradores (escrita real via service_role).
DROP POLICY IF EXISTS moderation_log_admin_all ON public.moderation_log;
CREATE POLICY moderation_log_admin_all ON public.moderation_log
    FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- ---------------------------------------------------------------------------
-- 7. Grants mínimos
-- ---------------------------------------------------------------------------

GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- Público (anon): somente leitura do que é público.
GRANT SELECT ON public.profiles TO anon, authenticated;
GRANT SELECT ON public.comments TO anon, authenticated;
-- ADR-007: média/contagem de notas são públicas (a policy sozinha não basta).
GRANT SELECT ON public.ratings TO anon, authenticated;

-- Autenticado: CRUD apenas nas próprias entidades (RLS filtra as linhas).
GRANT SELECT, INSERT, UPDATE, DELETE
    ON public.favorites,
       public.ratings,
       public.comments,
       public.watch_history,
       public.playlists,
       public.playlist_channels,
       public.reports
    TO authenticated;

-- Moderação: leitura para admins (RLS filtra); escrita fica com Edge Functions.
GRANT SELECT ON public.moderation_log TO authenticated;
GRANT INSERT, SELECT ON public.moderation_log TO service_role;

-- Funções auxiliares: acesso controlado.
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'supabase_auth_admin') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.handle_new_user() TO supabase_auth_admin';
    END IF;
END
$$;
