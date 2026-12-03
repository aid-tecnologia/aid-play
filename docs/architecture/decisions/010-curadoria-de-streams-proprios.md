# ADR-010 — Curadoria de streams próprios

**Status:** Aceito (03/12/2026)

## Contexto

O catálogo é derivado exclusivamente do IPTV-org (ADR-002), que cobre mal as emissoras locais brasileiras: canais como TV Cidade Verde, TV Meio Norte, TV O DIA e TV Antena 10 existem em `channels.csv`, mas ficam inativos por falta de stream — ou trazem apenas uma fonte de qualidade inferior. A primeira leva de emissoras locais chegou com URLs oficiais em mãos (cortesia das próprias emissoras), e o importador não tinha mecanismo para aceitá-las.

## Decisão

- Criar `catalog/curation/custom-streams.json`: lista de streams curados manualmente, mesclada ao catálogo em toda geração (`channelId`, `url` e `name` opcionais; `feed` e `format` inferidos).
- O `channelId` referencia o canal canônico do IPTV-org (ADR-001); canal inexistente em `channels.csv` é rejeitado — canal novo precisa primeiro existir upstream.
- URL duplicada de uma fonte já aceita é descartada (`custom_duplicate`), mas a entrada permanece no arquivo: se o IPTV-org perder a fonte no futuro, a curadoria a mantém no catálogo.
- Regras de segurança valem para ambos os arquivos de curadoria: URLs devem ser `http(s)`, e o relatório de saúde (`health`) também amostro os streams curados — URL curada que falha permanentemente deve ser removida ou corrigida à mão.
- O caminho oficial segue sendo o upstream: documentar e enviar PR ao `iptv-org/iptv` (`streams/br.m3u`, com `tvg-id` apontando para o canal de `channels.csv`) beneficia todo o ecossistema e reduz o custo de manutenção da curadoria local. Até o PR ser aceito, a curadoria local garante a disponibilidade no AID Play.

## Consequências

- Emissoras locais ficam disponíveis sem depender do ciclo de revisão do IPTV-org, e a curadoria sobrevive a re-importações.
- A URL curada não passa pelo filtro de `invalid-streams.json` na importação (a lista de falhas permanentes só suprime fontes do upstream); a saúde dela é atestada pela curadoria e monitorada pelo relatório `health`.
- Canal marcado como `closed` upstream permanece inativo mesmo com stream curado: a curadoria não ressuscita canal que a fonte canônica considera encerrado.
- O PR upstream, quando aceito, torna a entrada local redundante (deduplicada automaticamente) — nenhum passo extra é necessário.

## Alternativas consideradas

- **Somente PR no IPTV-org:** alinhado ao espírito do catálogo, mas deixa as emissoras fora do app por tempo indefinido (revisão upstream não tem SLA) e não serve para fontes que o IPTV-org rejeita por critérios próprios.
- **Banco de canais próprio (IDs independentes do IPTV-org):** quebra o identificador canônico de ADR-001 e duplica metadados (nome, logo, país) que o upstream já mantém.
