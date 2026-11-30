# Matriz de dispositivos (Fase 7)

Critérios ADR-005: reprodução em pelo menos 3 dispositivos/API levels, tela cheia, rotação e tratamento de erros.

| Dispositivo | API | Arquitetura | Cobre | Resultado |
|---|---|---|---|---|
| M8 4G (físico) | 29 (Android 10) | ARM 32-bit | Navegação, favoritos, histórico, auth, comunidade, listas, UI | ✅ sem crashes; player com limitação de codec (ver abaixo) |
| Emulador `listai` (Android Studio) | 32 (Android 12) | arm64 | Player HLS, fullscreen, rotação, onboarding | ✅ reprodução real, landscape → portrait, sem interromper |
| Terceiro dispositivo/API | — | — | pendente | ⏳ não disponível no ambiente de desenvolvimento |

## Achados por dispositivo

### M8 4G (API 29)
- Fluxos principais (home, explorar, detalhes, favoritos, histórico, perfil, configurações, listas) executados sem exceções no logcat.
- Firebase Crashlytics/Analytics inicializados.
- Supabase Auth e escritas de comunidade funcionando.
- **Player:** o hardware falhou ao iniciar o codec H.264 1280×720 (`MediaCodec.start failed`); o app exibiu corretamente o estado de erro amigável com "Tentar novamente". Trata-se de limitação do aparelho, não da lógica do player.

### Emulador `listai` (API 32)
- Reprodução HLS real do canal `AWTV.br` bem-sucedida (`https://awtv.nuvemplay.live/hls/stream.m3u8`).
- Tela cheia entrou em landscape e voltou ao portrait ao sair, com reprodução contínua.
- Onboarding e home validados visualmente.

## Critérios ADR-005

| Critério | Situação |
|---|---|
| Primeiro frame ≤ 5 s em conexão boa | ⚠️ reprodução confirmada; tempo exato ainda não instrumentado no evento `first_frame` |
| ≥ 3 dispositivos/API levels | ⚠️ 2 validados |
| Rotação/restauração | ✅ |
| Fallback com 2 fontes reais | ⏳ validado apenas com porta falsa |

## Próximos passos

1. Rodar o app em um terceiro dispositivo (ou emulador com API 35).
2. Instrumentar timestamp do primeiro frame no evento de telemetria.
3. Selecionar canal com duas fontes válidas para medir fallback real.
