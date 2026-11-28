# ADR-004 — Moderação mínima no MVP

**Status:** Aceito (28/11/2026)

## Contexto

O plano prevê denúncias e moderação administrativa na Fase 6, mas coloca o painel administrativo web fora do MVP. Sem definir como moderar, a funcionalidade fica impossível de entregar.

## Decisão

- `profiles` terá campo `role` (`user` | `admin`), atribuído apenas no Supabase Dashboard.
- `comments.status` assume `visible`, `hidden` ou `removed`.
- Regra automática: **N denúncias distintas** (N configurável, inicialmente 3) ocultam o comentário; a ação é reversível.
- Toda ação administrativa passa por **Edge Function com `service_role`**. A chave privilegiada nunca é distribuída ao aplicativo — apenas a chave `anon`.
- A revisão manual é feita no próprio Supabase Dashboard; registros de moderação ficam em `moderation_log` com autor, alvo e motivo.
- Denúncias de canais/streams seguem o mesmo fluxo e alimentam a curadoria do catálogo (ADR-002).

## Consequências

- Moderação existe no MVP sem construir um painel web.
- A regra automática pode ocultar conteúdo legítimo; por isso é configurável, reversível e auditável.
- Exige pelo menos um administrador designado antes da publicação.

## Alternativas consideradas

- **Painel administrativo web no MVP:** fora do escopo e atrasaria a publicação.
- **Moderação apenas reativa (sem regra automática):** deixa conteúdo ofensivo visível até revisão humana.
