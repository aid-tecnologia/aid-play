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

- O ExoPlayer recebeu o manifest e tentou decodificar H.264 1280×720, mas o codec do aparelho falhou:

```
MediaCodecVideoRenderer error, index=0, format video/avc 1280x720
Caused by: java.lang.IllegalArgumentException: start failed
```

- O app exibiu corretamente o **estado de erro amigável** com "Tentar novamente" — captura anexada. Trata-se de limitação de hardware deste aparelho, não da lógica do player.

## Critérios ADR-005

| Critério | Situação |
|---|---|
| Primeiro frame ≤ 5 s em conexão boa | ⚠️ reprodução confirmada no emulador; medição exata do tempo ainda não instrumentada |
| Reprodução em ≥ 3 dispositivos/API levels | ⚠️ 2 dispositivos validados (API 29 com falha de codec, API 32 com sucesso); falta um terceiro |
| Rotação automática e restauração | ✅ validada no emulador |
| Fallback em 8 s ou erro de fonte | ✅ validado com porta falsa; stream real com 2 fontes ainda pendente |

## Próximos passos

1. Instrumentar o evento `first_frame` com timestamp para medir o tempo exato até o primeiro frame.
2. Validar em um terceiro dispositivo/API level.
3. Selecionar um canal com duas fontes válidas para validar o fallback real.
