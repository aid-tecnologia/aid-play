# Validação do player (Fase 3)

Relatório de aceite do ADR-005 — atualizado em 29/11/2026.

## Implementação

| Item | Estado | Evidência |
|---|---|---|
| Porta `VideoPlayerPort` | ✅ | `app/lib/features/player/domain/video_player_port.dart` |
| Adapter `video_player` (ExoPlayer/AVPlayer) | ✅ | `app/lib/features/player/data/video_player_adapter.dart` |
| Tela cheia + orientação horizontal | ✅ | validado no emulador (landscape → portrait ao sair) |
| Identificação do canal (nome, logo, LIVE) | ✅ | widget test + capturas no aparelho e emulador |
| Controles play/pause | ✅ | widget test com porta falsa |
| Tratamento de erros e nova tentativa | ✅ | widget test; mensagem amigável em pt-BR |
| Seleção de fontes | ✅ | chips de fontes; fallback automático em 8 s |
| Telemetria de reprodução | ✅ | eventos `playback_start`, `first_frame`, `source_fallback` via Firebase Analytics |
| Wakelock durante a reprodução | ✅ | `wakelock_plus` no ciclo de vida |

## Testes automatizados

**15 testes Dart** no total, sendo **4 específicos do player** (identificação, play/pause, fullscreen, erro + fallback). `flutter analyze` sem issues e `dart format --set-exit-if-changed` limpo.

## Stream real

- Canal: `AWTV.br` — `https://awtv.nuvemplay.live/hls/stream.m3u8`
- HTTP no ambiente de desenvolvimento: **200 OK**
- O catálogo marca a fonte como `[Geo-blocked]`.

### Emulador `listai` (Android 12 / API 32, arm64)

- Navegação: Explorar → busca "AWTV" → detalhes → **Assistir ao vivo**
- **Reprodução bem-sucedida**: vídeo HLS ao vivo exibido com controles sobrepostos; botão de pause visível indica `isPlaying=true`. Captura anexada.
- **Tela cheia**: ao tocar no ícone, o sistema rotacionou para landscape e exibiu o aviso nativo "Viewing full screen"; ao sair, a orientação voltou para portrait e a reprodução continuou. Capturas anexadas.
- Correção aplicada após o teste: linha de avaliação com 5 estrelas estourava 31 px em telas estreitas — trocados `IconButton` por ícones com área de toque compacta.

### Dispositivo físico M8 4G (Android 10 / API 29, ARM 32-bit)

- O ExoPlayer recebeu o manifest, mas o decodificador de hardware falhou:

```
MediaCodecRenderer: Failed to initialize decoder: OMX.MTK.VIDEO.DECODER.AVC
java.lang.IllegalArgumentException: start failed
```

- O `video_player_android` 2.13.0 não habilita fallback de decodificador, então a falha do hardware encerrava a reprodução com "Não foi possível reproduzir esta transmissão".
- **Correção (30/11/2026):** fork local mínimo do plugin com `DefaultRenderersFactory(context).setEnableDecoderFallback(true)` nas fábricas de player (ver ADR-005 e `app/plugins/video_player_android/README.patch.md`). O hardware continua preferido; o codec de software (`media.swcodec`) entra como fallback.
- **Validação no aparelho:** canal `+MaisUm.br` (HLS 720p) reproduziu com sucesso após a correção — primeiro frame, botão de pause e continuidade da transmissão confirmados por captura. O log ainda registra a tentativa falha do decodificador MTK, seguida de `Codec2Client: Available Codec2 services: "software"`; isso é esperado e não gera mais erro na UI.
- Canais marcados como `[Geo-blocked]` no catálogo (ex.: `101tvCadiz.es`) continuam falhando por **origem** (`Source error`) — comportamento correto de fallback de fontes, sem relação com o codec.
- `ESPN.br` (30/11/2026): exigiu duas correções além do codec — permitir cleartext HTTP (`network_security_config.xml`) e preservar fontes com `id` repetido no catálogo (chave composta no SQLite + desambiguação no importador). Após as correções, o aparelho exibiu **Fonte 1 e Fonte 2** e reproduziu a transmissão ao vivo (1080p) sem erros de origem.

## Limitações conhecidas de desempenho (M8 4G)

| Item | Situação |
|---|---|
| Decodificador de hardware | `OMX.MTK.VIDEO.DECODER.AVC` falha no `start()` em qualquer resolução; o aparelho só reproduz via codec de software |
| Fluidez | superfície de vídeo ~18 fps no ESPN.br (1080p) e ~13 fps no +MaisUm.br (720p), contra ~58 fps da UI sem vídeo |
| Causa | decodificação/renderização por software em ARM 32-bit; **sem** eventos de buffering/underrun no log (não é rede) |
| Variantes do ESPN.br Fonte 1 | uma única (1080p, ~3 Mbps) — não há rendição menor para o track selector |
| Mitigação testada sem sucesso | `AsynchronousMediaCodecAdapter.Factory` (package-private/API incompatível com Media3 1.9.2); instrumentação removida |
| Mitigação disponível | preferir fontes de menor resolução quando existirem no catálogo (ex.: ESPN.us 432p, ESPN.nl 360p). Canais com uma única fonte HD não têm solução por configuração |
| Fontes ESPN.br | Fonte 1 toca; Fonte 2 (`190.83.2.182:8090`) expira em 8 s; troca manual entre fontes funciona, fallback automático "para trás" não |

> O app garante reprodução sem erro de fonte neste aparelho, **não** taxa de quadros estável. Ver também `docs/product/device-matrix.md`.

## Critérios ADR-005

| Critério | Situação |
|---|---|
| Primeiro frame ≤ 5 s em conexão boa | ⚠️ reprodução confirmada no emulador; medição exata do tempo ainda não instrumentada |
| Reprodução em ≥ 3 dispositivos/API levels | ⚠️ 2 dispositivos validados (API 29 com fallback de software, API 32 com hardware); falta um terceiro |
| Rotação automática e restauração | ✅ validada no emulador |
| Fallback em 8 s ou erro de fonte | ✅ validado com porta falsa; stream real com 2 fontes ainda pendente |

## Próximos passos

1. Instrumentar o evento `first_frame` com timestamp para medir o tempo exato até o primeiro frame.
2. Validar em um terceiro dispositivo/API level.
3. Selecionar um canal com duas fontes válidas para validar o fallback real.
