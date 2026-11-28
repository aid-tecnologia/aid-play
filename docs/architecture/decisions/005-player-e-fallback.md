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
