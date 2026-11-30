# ADR-008 — Conformidade legal e publicação

**Status:** Aceito (28/11/2026)

## Contexto

O AID Play agrega streams de terceiros obtidos do IPTV-org. O aplicativo não hospeda vídeos, mas a Google Play analisa rigorosamente apps desse tipo. O plano original tratava o tema apenas como diretriz genérica, sem checklist de publicação.

## Decisão

- Listar apenas streams de fontes públicas presentes no IPTV-org; **não** incluir canais com DRM, paywall ou geobloqueio conhecido.
- O aplicativo não hospeda, não retransmite e não modifica os vídeos — apenas reproduz diretamente na fonte autorizada.
- Manter canal de remoção rápida (contato + atualização do catálogo) mediante solicitação do titular de direitos.
- Termos de uso e política de privacidade explicitam a agregação de streams de terceiros e a responsabilidade da fonte.
- A Fase 8 inclui checklist obrigatório: Data safety, classificação de conteúdo, público-alvo, nível de API alvo, App Signing (ADR-008 complementar à diretriz de assinatura) e revisão das políticas para apps de streaming de terceiros.
- Nenhuma chave privilegiada do Supabase é embarcada no app (ADR-004).

## Consequências

- Risco legal reduzido, mas não eliminado — publicação permanece sujeita à revisão da Google.
- Pode exigir curadoria ativa do catálogo e remoção de canais problematicamente licenciados.
- Evita reprovação por políticas de privacidade e conteúdo de terceiros.

## Alternativas consideradas

- **Publicar sem curadoria:** risco de remoção da loja e danos à marca.
- **Hospedar os streams:** custo proibitivo e risco legal muito maior.

## Atualização (30/11/2026) — geobloqueio efetivo

A regra "não incluir geobloqueio conhecido" estava apenas documentada: o
importador publicava as fontes `[Geo-blocked]` do IPTV-org e o app as exibia
como "AO VIVO", embora nunca reproduzissem. No catálogo publicado havia 418
canais ativos cujas únicas fontes eram geo-bloqueadas.

Decisão: aplicar a regra em duas camadas:
1. `parse_streams` rejeita fontes com `geo-block`/`geoblock` no nome e contabiliza
   o motivo no relatório (`geo_blocked`), para gerações futuras do catálogo.
2. O SQLite do app (migração v3) desativa canais sem fonte reproduzível e a
   consulta de listagens filtra `active = 1`. Isso corrige imediatamente o
   catálogo já publicado, sem precisar regenerar todos os chunks.

Validação no Moto Z3 Play: `user_version 3`, 3.164 canais ativos (antes 9.577),
zero ativos sem fonte e zero ativos somente com geo-block; `AMC.us` e
`CartoonNetwork.us` saíram das listagens, `ESPN.br` permaneceu.
