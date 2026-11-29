# ADR-006 — Idioma da interface

**Status:** Aceito (28/11/2026)

## Contexto

O plano e a empresa são brasileiros, mas os 18 protótipos em `specs/` foram escritos em inglês ("Featured Live", "On Air Now"). Sem uma decisão, a implementação pode misturar idiomas.

## Decisão

- **pt-BR é o idioma base e único do MVP.**
- Todos os textos da interface ficam em arquivos ARB, gerenciados por `intl`.
- Os protótipos em inglês são tratados como referência visual; seus textos devem ser traduzidos ao implementar cada tela.
- A arquitetura de i18n é preparada desde a Fase 2 para adicionar outros idiomas sem refatoração.
- Filtros por idioma dos canais são independentes do idioma da interface.

## Consequências

- Consistência entre produto, equipe e público inicial.
- Pequeno trabalho extra de tradução dos protótipos.
- Facilita expansão futura para outros mercados, que o catálogo multinacional já permite.
- Implementado na Fase 2 com `app_pt.arb` + `app_pt_BR.arb` (55 chaves) e validado no dispositivo.

## Alternativas consideradas

- **Inglês como base:** alinhado aos protótipos, mas desalinhado com o público e a documentação do produto.
- **Bilingue desde o MVP:** dobra o esforço de tradução e testes sem demanda validada.
