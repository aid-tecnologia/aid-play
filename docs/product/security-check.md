# Verificação de segurança (Fase 7)

Relatório de segurança do MVP — atualizado em 29/11/2026.

## Chaves e segredos

| Item | Situação |
|---|---|
| Supabase publishable key | apenas em `app/env.dev.json` (ignorado pelo Git) e passada por `--dart-define-from-file` |
| Supabase service_role | **nunca** no app; a moderação usa funções `SECURITY DEFINER` no banco (ADR-004) |
| Senha do Postgres | nunca fornecida ao app nem versionada |
| Firebase | apenas `google-services.json` (configuração pública), sem credenciais de servidor |
| Varredura no repositório | `git grep` por `sb_secret`, `service_role` com token e senhas: **nenhum resultado** |

## RLS validada com dados reais

| Teste | Resultado |
|---|---|
| Leitura de `favorites` de outro usuário | ✅ vazia (usuário A não vê favoritos de B) |
| Edição de comentário alheio | ✅ negada pela RLS (0 linhas alteradas) |
| Denúncia duplicada do mesmo usuário/alvo | ✅ 409 (UNIQUE) |
| `set_comment_status` por não-admin | ✅ 403 com mensagem em pt-BR |
| `set_comment_status` por admin | ✅ comentário revertido + `moderation_log` com `admin_id` |
| Inserção em `profiles` com `role='admin'` pelo cliente | ❌ sem policy de INSERT; apenas o trigger cria perfil |
| Escalada de privilégio via UPDATE em `profiles` | ❌ bloqueada por `guard_profile_fields()` |

Tabelas com RLS habilitada: `profiles`, `favorites`, `ratings`, `comments`, `watch_history`, `playlists`, `playlist_channels`, `reports`, `moderation_log` (9/9).

## Cliente

- Checksum SHA-256 de todos os chunks do catálogo validado antes da descompressão (ADR-002).
- Falha de checksum **não apaga** o cache local (teste automatizado).
- Sem rede, a consulta local continua funcionando (teste automatizado).
- Erros de reprodução são traduzidos para mensagem amigável; detalhe técnico fica em texto secundário.
- Nenhuma WebView é usada para reproduzir conteúdo de terceiros.
- **Cleartext HTTP é permitido** (`network_security_config.xml`) porque ~21% das fontes HLS do IPTV-org usam `http://` (muitas em IP direto). Sem isso o ExoPlayer bloqueia as fontes com `CleartextNotPermittedException` (ex.: ESPN.br). Supabase, catálogo e telemetria continuam exclusivamente em HTTPS.

## Pendências

- Testes de penetração automatizados (sqlmap/owasp-zap) não executados neste MVP.
- Revisão de políticas da Play Store para apps agregadores de streams ainda faz parte da Fase 8.
