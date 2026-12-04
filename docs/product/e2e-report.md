# Relatório de testes E2E e auditoria (Fase 7 → 8)

Data: 29–30/11/2026. Ambiente: Flutter 3.50.1, dispositivo físico M8 4G (Android 10 / API 29), emulador `listai` (Android 12 / API 32), Supabase `gvqaorgjqfaljyfyhcfm`, catálogo IPTV-org publicado no GitHub.

## 1. Execução automatizada

| Comando | Resultado |
|---|---|
| `flutter analyze` | ✅ sem issues |
| `dart format --set-exit-if-changed lib test` | ✅ |
| `flutter test --timeout 60s` | ✅ 81 testes |
| `python3 -m unittest discover -s tests` (importador) | ✅ 16 testes |
| `dart run tool/verify_catalog.dart` | ✅ manifest + chunk `br` + aliases com checksum |
| `flutter build apk --debug --flavor dev` | ✅ |

## 2. Fluxos validados no dispositivo/emulador

| # | Fluxo | Resultado |
|---|---|---|
| 1 | Splash → onboarding → home (dados reais do catálogo) | ✅ |
| 2 | Home: destaques, categorias, países, populares, mais bem avaliados (RPC) | ✅ |
| 3 | Explorar: busca "Globo" (14 canais), filtros, ordenação | ✅ |
| 4 | Detalhes do canal: logo, metadados, streams, avaliações, comentários, similares, adicionar à lista | ✅ |
| 5 | Player: stream HLS real no emulador e no M8 4G (fallback de decodificador), tela cheia e rotação | ✅ |
| 6 | Favoritos: adicionar, persistir após reinício, remover | ✅ |
| 7 | Histórico: registrar, "continuar assistindo", agrupar por data, limpar | ✅ |
| 8 | Perfil: nome/e-mail do usuário logado, contadores reais, atalhos | ✅ |
| 9 | Configurações: preferências persistidas, sincronização manual | ✅ |
| 10 | Sign in / sign up no aparelho com usuário real do Supabase | ✅ |
| 11 | Avaliação 5★ + comentário salvos e exibidos | ✅ |
| 12 | Denúncia → ocultação automática aos 3 votos → reversão por admin, com log | ✅ |
| 13 | Listas: criar (pública/privada), adicionar canal, ver no aparelho | ✅ |
| 14 | Rankings: RPCs retornaram canais corretos e seção da home exibiu resultado | ✅ |
| 15 | Offline: cache do catálogo preservado quando manifest/chunk falham (teste automatizado) | ✅ |

## 3. Backend validado via REST (RLS)

- Leitura pública de `profiles`, `comments` e `ratings` (200).
- Isolamento de favoritos entre usuários (vazio para outro token).
- Edição de comentário alheia negada (nenhuma linha alterada).
- Denúncia duplicada → 409.
- `set_comment_status` por não-admin → 403; por admin → 204 + log `manual_visible`.
- `get_popular_channels` → Globo.br (3), RedeGlobo.br (1).
- `get_top_rated_channels` → RedeGlobo.br (5,0), Globo.br (4,0).
- `playlists` com GRANT SELECT público aplicado (200) — listas privadas continuam filtradas pela RLS.

## 4. Bugs encontrados pelas auditorias e corrigidos

| # | Bug | Correção |
|---|---|---|
| 1 | **Player "Próximos" reutilizava a tela**: `context.go('/player/:id')` mantinha o mesmo `pageKey`, então `initState` não rodava e vídeo/fonte/histórico permaneciam do canal anterior | `ValueKey('player-<channelId>')` na rota + troca para `context.push` |
| 2 | **Preparo concorrente do player**: retry/fallback/troca manual podiam sobrepor controllers e emitir eventos de geração antiga | Geração monotonicamente crescente + fila serial de preparos + cancelamento dos timers |
| 3 | **`currentUserIdProvider` estático**: login após abrir comentários deixava a comunidade achando que ainda era anônimo | Provider derivado de `authStateProvider` (reativo) em ratings e listas |
| 4 | **Anônimo não via avaliações**: `listByChannel` retornava vazio sem sessão, apesar da RLS pública | Early return removido |
| 5 | **Sincronização ADR-003 só manual**: dados locais nunca subiam no login | `migrate()` disparada (fire-and-forget) no sign-in/sign-up; timestamp real devolvido quando já migrado; snackbar de conflito |
| 6 | **Reconciliação apagava nome/logo** dos favoritos vindos do remoto | Mesclagem preserva metadados locais |
| 7 | **Histórico remoto duplicava** em cada sincronização | `onConflict: 'user_id,channel_id'` + migration `0003_history_unique.sql` |
| 8 | **`gb` não existe no catálogo** (o código é `uk`) e aliases com checksum inválido quebravam o provider | `uk` corrigido; aliases dentro do tratamento de erro |
| 9 | **Verificação de e-mail ignorava o OTP e não atualizava a sessão** | `refreshSession()` adicionado à porta e chamado no botão "Verificar" |
| 10 | **`_syncNow` sem try/catch** e botão sempre ativo | Try/catch, snackbar de falha e estado `_syncing` |
| 11 | **GRANT SELECT faltando em `playlists`** para listas públicas | Concedido e registrado na migration 0002 |
| 12 | **Player falhava no M8 4G (API 29)**: `OMX.MTK.VIDEO.DECODER.AVC` dava `start failed` e o ExoPlayer não tentava o codec de software | Fork local mínimo do `video_player_android` com `setEnableDecoderFallback(true)`; validado no aparelho com `+MaisUm.br` |
| 13 | **ESPN.br falhava com `Source error`**: fontes HLS são HTTP e o Android bloqueia cleartext por padrão | `network_security_config.xml` com `cleartextTrafficPermitted="true"`; validado no aparelho |
| 14 | **ESPN.br tinha só uma fonte (a fora do ar)**: o catálogo repete `ESPN.br@SD` em duas URLs e o SQLite usava `id` como `PRIMARY KEY`, descartando uma | Chave composta `(channel_id, id, url)` + migração v2 com re-sync; importador desambigua ids repetidos. Aparelho passou a exibir 2 fontes e reproduziu a fonte 1080p |
| 15 | **Canais listados como "AO VIVO" sem fonte reproduzível**: 418 canais ativos no catálogo tinham apenas fontes `[Geo-blocked]` | Importador rejeita `geo-block`/`geoblock`; migração v3 desativa no app canais sem fonte válida e listagens filtram `active = 1`. Validado no Moto Z3: zero ativos sem fonte; `AMC.us`/`CartoonNetwork.us` fora da lista, `ESPN.br` mantido |
| 16 | **Relatório de saúde nunca era usado**: 234 streams inválidos detectados (39 com falha permanente) continuavam publicados | Importador consome `invalid-streams.json` e descarta `http_error`/`invalid_playlist`; timeouts e erros de rede permanecem. Próxima regeneração do catálogo aplica o filtro |
| 17 | **Fonte morta prendia o usuário no erro** e a troca rápida gerava `Bad state: No active player with ID` | Fallback percorre todas as fontes (com volta ao início) e o adapter descarta o controller antigo após o frame. Validado no Moto Z3: Fonte 2 do ESPN falha e o app retoma sozinho na Fonte 1 |
| 18 | **RedeGlobo.br e SporTV2.br listados como AO VIVO**: todas as fontes retornam HTTP 403/falham e não entraram na amostra de saúde | Auditoria completa (16.973 URLs) publicou 5.751 falhas no relatório; app busca o relatório a cada sync, mas desde a v8 o selo **SEM FONTE** depende apenas de não haver transmissões listadas: canais com fontes (mesmo com alguma falha no relatório) voltam a ser LIVE e usam o fallback. Validado no Moto Z3: `RedeGlobo.br`, `GloboNews.br` e `SporTV2.br` ativos com transmissões; canais sem nenhuma fonte (ex.: `Globo.pt`) seguem com selo. Recuperação e canais novos são automáticos |
| 19 | **Voltar do sistema fechava o app direto** nas telas fora do `MainShell` (onboarding, login, cadastro, recuperação e verificação): elas não tinham o `PopScope` que pede confirmação na home, então um único voltar encerrava o app sem aviso | `BackGuard` compartilhado (`app/lib/shared/widgets/back_guard.dart`): volta na pilha quando há tela anterior, senão navega para o passo anterior (ex.: login) ou pede confirmação antes de sair; `MainShell` passou a reusar o mesmo diálogo. Coberto por `app/test/shared/back_guard_test.dart` e validado no aparelho (onboarding pede confirmação; login volta para a home) |

## 5. Pendências / lacunas conhecidas (não bloqueiam a publicação)

- **Verificação de e-mail por código**: o app usa link de confirmação do Supabase; as caixas de OTP do protótipo ainda não validam os 6 dígitos. O botão agora atualiza a sessão, o que cobre o fluxo real.
- **Fidelidade visual**: podem ser refinados hero de categoria, sentiment do modal de avaliação, "Assistidos recentemente" na home e acabamento das telas de autenticação (OAuth e ajuda são decorativos). Ver `docs/product/ui-fidelity.md`. Estado de 03/12/2026: player com vídeo arredondado/LIVE pulsante/ícone HD/blur σ12 e divergências de modal, hero do canal, pills e scrim borrado fechadas (ver `docs/product/pixel-perfect-audit.md`).
- ~~Mensagens de erro cruas (`'$error'`)~~ **resolvido em 03/12/2026**: estados de erro usam `l10n.errorGeneric`.
- **ADR-005**: terceiro dispositivo/API level pendente. Fallback real parcial: no ESPN.br as duas fontes apareceram e a troca manual foi validada, mas a Fonte 2 está fora do ar (`SocketTimeoutException`), então falta validar a troca automática entre **duas fontes válidas**. ~~Quando a Fonte 2 falha, o app não volta sozinho para a Fonte 1~~ **resolvido em 03/12/2026**: o fallback agora recomeça da Fonte 1 em até 3 rodadas quando todas as fontes falham (`source_fallback_test.dart` cobre os 3 cenários).
- **Desempenho no M8 4G (API 29)**: decodificador H.264 de hardware inutilizável; reprodução por software com engasgos (~18 fps no ESPN 1080p, ~13 fps no +MaisUm 720p, contra ~58 fps da UI sem vídeo), sem buffering/underrun — gargalo é CPU, não rede. ESPN.br Fonte 1 tem apenas uma variante (1080p/~3 Mbps). Medidas e opções de mitigação em `docs/product/device-matrix.md` e `docs/product/player-validation.md`.
- **Dados de teste**: usuários `mailinator.com` e `aidplay_teste2` com `role='admin'` devem ser limpos/revertidos antes da produção.
- **Migration 0003**: `GRANT SELECT ON playlists` confirmado aplicado; a UNIQUE em `watch_history` foi disponibilizada em `supabase/migrations/0003_history_unique.sql`.

## 6. Cenários ainda manuais recomendados

1. Trocar entre canais em "Próximos" e conferir que o vídeo e o histórico acompanham o canal.
2. Tocar rapidamente entre fontes + retry e verificar congelamento/estado tardio.
3. Login anônimo → avaliar → editar/excluir próprio comentário sem novo pedido de login.
4. Sincronizar 3× seguidas e confirmar no Supabase que `watch_history` não duplicou.
5. Confirmar e-mail no navegador e voltar ao app sem reinstalar.
6. `- Modo avião`: catálogo em cache e erro amigável na sincronização.
