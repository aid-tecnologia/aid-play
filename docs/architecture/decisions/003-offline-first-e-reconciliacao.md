# ADR-003 — Offline-first e reconciliação de dados

**Status:** Aceito (28/11/2026)

## Contexto

O aplicativo deve ser utilizável sem cadastro: favoritos, histórico e preferências vivem no dispositivo. Quando o usuário cria conta, esses dados precisam subir para o Supabase sem perda e sem duplicação. As Fases 4 e 5 do plano tratavam a sincronização de forma vaga e sobreposta.

## Decisão

- **Antes do login:** SQLite é a fonte da verdade para favoritos, histórico e preferências.
- **No login:** executar uma migração **única** (flag local `migrated_at`) segundo estas regras:
  - **Favoritos e histórico:** união por `channel_id`, preservando o registro mais recente por `watched_at`/`created_at`.
  - **Avaliações:** last-write-wins por `updated_at`.
  - **Comentários:** existem apenas no servidor; nada é migrado.
  - **Listas personalizadas:** criadas somente após autenticação.
- Após a migração, o servidor passa a ser a fonte da verdade e o cache local é atualizado via leitura.
- O usuário é informado quando ocorre reconciliação com conflito.

## Consequências

- Nenhum dado local é descartado no login.
- A lógica de merge é isolada e testável unitariamente.
- Depende de relógio razoável no dispositivo para last-write-wins; isso é documentado e coberto nos testes.

## Alternativas consideradas

- **Descartar dados locais no login:** simples, mas inaceitável para a experiência do usuário.
- **Sincronização contínua em background:** mais custo e complexidade do que o MVP exige.
