-- AID Play — evita duplicação de histórico na reconciliação (ADR-003)
-- Idempotente. Depende da 0002 (já aplicada).

-- Remove duplicatas preservando o registro mais recente por usuário/canal.
DELETE FROM public.watch_history h
USING public.watch_history older
WHERE h.id > older.id
  AND h.user_id = older.user_id
  AND h.channel_id = older.channel_id;

ALTER TABLE public.watch_history
    DROP CONSTRAINT IF EXISTS watch_history_user_id_channel_id_key;
ALTER TABLE public.watch_history
    ADD CONSTRAINT watch_history_user_id_channel_id_key
    UNIQUE (user_id, channel_id);
