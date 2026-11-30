# ADR-005 — Player HLS e fallback de fontes

**Status:** Aceito (28/11/2026)

## Contexto

A reprodução é o coração do produto. O plano citava `video_player / ExoPlayer` mas deixava a validação como observação informal, sem critérios de aceite nem regra de troca de fonte.

## Decisão

- Usar `video_player` como baseline (ExoPlayer no Android, AVPlayer no iOS), validado com streams HLS reais na Fase 3 antes de fixar a biblioteca.
- Isolar o player atrás de uma porta `VideoPlayerPort`, permitindo substituí-lo por Media3 ou alternativa sem afetar regras de negócio.
- **Critérios de aceite:** primeiro frame em até 5 s em conexão boa; reprodução em pelo menos 3 dispositivos/API levels representativos; tela cheia e orientação horizontal apenas durante a reprodução, com restauração ao sair ou ao ativar o mini-player.
- **Fallback:** trocar automaticamente de fonte após 8 s de buffering contínuo ou erro HTTP 4xx/5xx, até 3 fontes por canal.
- Falhas são reportadas ao catálogo como `last_failure` (ADR-002); erros ao usuário são claros e oferecem nova tentativa manual.

## Consequências

- Dependência pequena e substituível.
- Necessário registro de telemetria de reprodução (ADR-007) para medir o que é "conexão boa" na prática.
- A orientação horizontal exige restauração explícita do `SystemChrome` ao sair do player.

## Alternativas consideradas

- **Media3/ExoPlayer direto via plugin:** mais controle, mas mais integração e manutenção no início.
- **Player webview:** maior risco de compatibilidade e segurança.

## Atualização (30/11/2026) — fallback de decodificador

O `video_player_android` 2.13.0 constrói o ExoPlayer com o `DefaultRenderersFactory`
padrão, que **não tenta decodificadores alternativos** quando o preferido falha.
Em chipsets MediaTek (M8 4G, API 29), `OMX.MTK.VIDEO.DECODER.AVC` falha no
`MediaCodec.start()` e a reprodução termina em erro, embora o serviço de codec de
software (`media.swcodec`) esteja disponível.

Decisão: manter um fork local mínimo do plugin em
`app/plugins/video_player_android`, alterando apenas as duas fábricas de player
para `DefaultRenderersFactory(context).setEnableDecoderFallback(true)`. O
decodificador de hardware continua preferido; o de software é usado somente como
fallback. O fork é declarado via `dependency_overrides` no `pubspec.yaml` e
protegido por teste estático em `app/test/features/player/`. Ao atualizar o
plugin, o patch deve ser reaplicado (instruções no `README.patch.md` do fork).

**Alternativa descartada:** reescrever o adapter com um plugin Media3 próprio —
mais controle, porém muito mais código e risco para ganhar o mesmo comportamento.

**Limitação residual:** em aparelhos sem decodificador H.264 de hardware
funcional, a reprodução por software não mantém taxa de quadros estável
(~18 fps no ESPN 1080p no M8 4G). Isso não é erro de fonte nem de rede — ver
medições em `docs/product/device-matrix.md`. O critério de aceite "primeiro
frame ≤ 5 s" continua válido, mas "reprodução fluída" só é garantida em
dispositivos com codec de hardware; quando o catálogo oferece renderizações
menores, elas devem ser preferidas nesses aparelhos.

**Atualização 2 (30/11/2026) — fallback completo e troca de controller:**

- O fallback passa a tentar **todas** as fontes do canal, voltando ao início da
  lista quando a última falha (`_failedSources` evita loops). Antes, selecionar
  manualmente uma fonte morta deixava o usuário preso no estado de erro.
- O adapter `video_player` passou a descartar o controller anterior **após o
  frame** da reconstrução do `VideoPlayer`; descartá-lo durante `prepare()`
  causava `Bad state: No active player with ID ...` na troca rápida de fontes.
- Validado no Moto Z3 Play: ao escolher a Fonte 2 do ESPN (fora do ar), o app
  volta automaticamente para a Fonte 1 e retoma a reprodução.
