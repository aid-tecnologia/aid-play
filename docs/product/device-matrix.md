# Matriz de dispositivos (Fase 7)

Critérios ADR-005: reprodução em pelo menos 3 dispositivos/API levels, tela cheia, rotação e tratamento de erros.

| Dispositivo | API | Arquitetura | Cobre | Resultado |
|---|---|---|---|---|
| M8 4G (físico) | 29 (Android 10) | ARM 32-bit | Navegação, favoritos, histórico, auth, comunidade, listas, UI | ✅ sem crashes; player reproduce via decodificador de software, com engasgos (ver abaixo) |
| Emulador `listai` (Android Studio) | 32 (Android 12) | arm64 | Player HLS, fullscreen, rotação, onboarding | ✅ reprodução real, landscape → portrait, sem interromper |
| Terceiro dispositivo/API | — | — | pendente | ⏳ não disponível no ambiente de desenvolvimento |

## Achados por dispositivo

### M8 4G (API 29)
- Fluxos principais (home, explorar, detalhes, favoritos, histórico, perfil, configurações, listas) executados sem exceções no logcat.
- Firebase Crashlytics/Analytics inicializados.
- Supabase Auth e escritas de comunidade funcionando.
- **Player:** o decodificador de hardware `OMX.MTK.VIDEO.DECODER.AVC` falha no `MediaCodec.start()` para qualquer resolução testada (284×160, 1280×720, 1920×1080). Com o fallback habilitado no fork do `video_player_android`, a reprodução acontece por codec de software (`c2.android.avc.decoder`), mas com engasgos.
- **Medição de desempenho (30/11/2026):** interface sem vídeo ~58 fps; com vídeo, a superfície cai para ~18 fps no ESPN.br (1080p) e ~13 fps no +MaisUm.br (720p). Não há eventos de `buffering`/underrun no log — o gargalo é decodificação/renderização por software, não a rede.
- **Manifest do ESPN.br Fonte 1:** uma única variante (1080p, ~3 Mbps); não há rendição menor para o `DefaultTrackSelector` escolher.
- **Tentativa descartada:** `AsynchronousMediaCodecAdapter.Factory` não é acessível/compatível com a API do Media3 1.9.2 usada pelo plugin (classe package-private); a instrumentação foi removida.
- **Fontes ESPN.br:** Fonte 1 (`181.78.197.59:8000`) reproduz; Fonte 2 (`190.83.2.182:8090`) expira em 8 s (`SocketTimeoutException`). A troca manual entre elas funciona.

### Limitações conhecidas de desempenho

- Aparelhos sem decodificador H.264 de hardware funcional não conseguem reproduzir HLS HD com fluidez. O app garante **somente áudio/vídeo contínuo sem erro de fonte**, não taxa de quadros estável.
- A única mitigação viável no produto é preferir fontes de menor resolução/bitrate **quando o catálogo as oferece** (ex.: `ESPN.us` 432p, `ESPN.nl` 360p). Canais com uma única variante HD, como `ESPN.br`, não podem ser melhorados por configuração do player.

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
3. Selecionar canal com duas fontes válidas para medir fallback real (no ESPN.br a Fonte 2 está fora do ar; a troca manual foi validada).
4. Avaliar preferência por fontes de menor resolução em aparelhos sem decodificador de hardware funcional.
