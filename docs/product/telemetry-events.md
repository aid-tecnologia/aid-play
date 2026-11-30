# Eventos de telemetria e privacidade (ADR-007)

O app usa **Firebase Crashlytics + Analytics**. A inicialização está em `app/lib/core/telemetry/app_telemetry.dart`; quando o Firebase não está configurado, a telemetria é desativada sem quebrar o app.

## Eventos enviados

| Evento | Parâmetros | Onde é disparado |
|---|---|---|
| `playback_start` | `channel_id`, `source_index` | `PlayerScreen._prepare` |
| `first_frame` | `channel_id`, `source_index` | `PlayerScreen._onPlayerState` (status `ready`) |
| `source_fallback` | `channel_id`, `from_source` | `PlayerScreen._useNextSource` |
| `history_recorded` | `channel_id` | `PlayerScreen._recordHistory` |

## Auditoria de PII

| Campo | Enviado? | Justificativa |
|---|---|---|
| e-mail | ❌ | nunca passado para `AppTelemetry.logEvent` |
| `user_id` do Supabase/Auth | ❌ | autenticação é local ao Supabase, sem ponte com Analytics |
| nome de usuário | ❌ | não usado em eventos |
| IP/localização | ⚠️ | coletado automaticamente pelo Firebase, conforme configuração padrão do SDK; documentado na política de privacidade |
| `channel_id` | ✅ | identificador público e estável do catálogo IPTV-org (ADR-001) |
| índice da fonte | ✅ | inteiro 0..2, sem URL (URLs podem conter tokens) |

**URLs de stream nunca são enviadas** — apenas o índice da fonte escolhida. Isso evita vazar links tokenizados do catálogo (ADR-008).

## Verificação

- Busca por `logEvent(` no código: todos os eventos usam somente `channel_id` e índices.
- Nenhuma chave `service_role`, senha ou segredo aparece no repositório versionado (varredura `git grep` em 29/11/2026).
- O arquivo `app/env.dev.json` contém apenas URL e publishable key e está no `.gitignore`.
