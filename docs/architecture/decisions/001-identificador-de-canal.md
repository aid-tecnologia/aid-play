# ADR-001 — Identificador canônico de canal

**Status:** Aceito (28/11/2026)

## Contexto

Favoritos, avaliações, comentários, histórico e listas referenciam canais. O catálogo do IPTV-org é externo e seus registros podem mudar de nome, slug ou ser removidos. Usar um identificador instável quebraria todos os dados comunitários.

## Decisão

- Adotar o campo `id` do `channels.json` do IPTV-org como `channel_id` canônico e **imutável** em todas as tabelas comunitárias e no catálogo.
- Nunca usar nome, slug ou URL de stream como chave.
- Criar a tabela lógica `channel_aliases` (`old_id`, `canonical_id`, `created_at`) no catálogo. Quando o importador detectar uma renomeação (heurística: nome + país + logo), registrar o alias e resolver referências antigas.
- Canais removidos do IPTV-org são marcados como `deprecated`, nunca apagados, para preservar o histórico do usuário.

## Consequências

- Referências comunitárias permanecem válidas mesmo após renomeação.
- O importador precisa de lógica de detecção e resolução de aliases.
- Um canal recriado com novo `id` é tratado como canal novo; o alias só cobre renomeações reconhecidas.

## Alternativas consideradas

- **UUID próprio no app:** quebra o join direto com o catálogo e exige tabela de mapeamento em todo lugar.
- **Slug do nome:** mutável e suscetível a colisão entre países.
- **Hash da URL do stream:** instável, porque um canal tem múltiplas fontes que mudam com frequência.
