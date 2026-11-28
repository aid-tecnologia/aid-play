# ADR-009 — Identidade visual: tokens canônicos

**Status:** Aceito (28/11/2026)

## Contexto

`specs/aid_play/DESIGN.md` descrevia uma paleta narrativa (`primary #7657F6`, `background #0B0D12`, texto `#F5F6FA`) diferente dos tokens do frontmatter e dos 18 `code.html` (`primary #cabeff`, `primary-container #7657F6`, `surface #111318`, texto `#e2e2e9`). Implementar a partir de fontes divergentes geraria telas inconsistentes.

## Decisão

- Os **tokens do frontmatter de `DESIGN.md`** são a fonte canônica de cores, tipografia, espaçamento e raio.
- `#7657F6` é o **primary-container**, usado em CTAs e estados selecionados; `#cabeff` é o **primary** da escala tonal.
- A seção narrativa de cores foi reescrita para refletir os tokens. Valores antigos (`#0B0D12`, `#F5F6FA`, `#F05B65`) estão descontinuados.
- Qualquer novo componente deve usar tokens, nunca valores hex isolados.

## Consequências

- Mockups, código e documentação usam a mesma paleta.
- Revisão visual dos protótipos existentes permanece válida.
- Mudanças futuras de tema passam a ser feitas nos tokens.

## Alternativas consideradas

- **Adotar a paleta narrativa:** exigiria reescrever os 18 protótipos e o frontmatter.
- **Manter as duas:** fonte de bugs visuais e retrabalho na implementação.
