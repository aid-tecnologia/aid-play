# Schema do Supabase — dados comunitários

Este documento descreve o schema implementado por
[`supabase/migrations/0001_init.sql`](../../supabase/migrations/0001_init.sql)
(tabelas, RLS e trigger de perfil) e por
[`supabase/migrations/0002_discovery.sql`](../../supabase/migrations/0002_discovery.sql)
(RPCs de ranking e moderação automática, Fase 6). Ele cobre **apenas** os dados
de usuários/comunidade. O catálogo do IPTV-org não entra no banco: segue em
`manifest.json` + chunks versionados
([`catalog-schema.md`](catalog-schema.md), ADR-001/ADR-002).

O `channel_id` das tabelas abaixo é sempre o identificador canônico imutável
do catálogo. Canais removidos continuam referenciáveis pelo histórico.

## Como aplicar

O projeto Supabase já existe. A migração não é aplicada automaticamente pelo
repositório — é aplicada de forma explícita por quem tem credencial de
administrador do projeto:

```bash
# uma vez, associar o diretório ao projeto remoto
supabase link --project-ref <ref>

# aplicar as migrations pendentes
supabase db push

# opcional: conferir o estado/diff antes de publicar
supabase db diff --linked
```

Para desenvolvimento local (`supabase start`), as migrations entram via
`supabase db reset`. Ambas são **idempotentes** (`CREATE TABLE IF NOT EXISTS`,
`CREATE INDEX IF NOT EXISTS`, `DROP POLICY IF EXISTS` + `CREATE POLICY`,
`DROP TRIGGER IF EXISTS`, `DROP FUNCTION IF EXISTS` + `CREATE FUNCTION` /
`CREATE OR REPLACE FUNCTION`), então reaplicá-las não duplica policies,
funções ou triggers nem apaga dados.

> Nunca versionar URL de banco, senha, `service_role` ou token de acesso ao
> projeto. O `--project-ref` é apenas o identificador público do projeto.

## Tabelas

Todas as tabelas ficam no schema `public` e têm RLS habilitado. `id` é
`uuid` com `gen_random_uuid()` (exceto `profiles.id`, que é o `auth.users.id`).

| Tabela | Colunas | Restrições |
|---|---|---|
| `profiles` | `id uuid`, `username text`, `display_name text`, `avatar_url text`, `role text`, `created_at timestamptz` | `id` PK + FK `auth.users(id) ON DELETE CASCADE`; `username` UNIQUE; `role` DEFAULT `'user'`, CHECK (`user`, `admin`); `created_at` DEFAULT `now()` |
| `favorites` | `id`, `user_id uuid`, `channel_id text`, `created_at timestamptz` | FK `auth.users(id) ON DELETE CASCADE`; `channel_id NOT NULL`; UNIQUE (`user_id`, `channel_id`) |
| `ratings` | `id`, `user_id uuid`, `channel_id text`, `score integer`, `created_at`, `updated_at timestamptz` | FK cascade; `score` CHECK `1..5`; UNIQUE (`user_id`, `channel_id`); `updated_at` DEFAULT `now()` (last-write-wins, ADR-003) |
| `comments` | `id`, `user_id uuid`, `channel_id text`, `content text`, `status text`, `created_at`, `updated_at timestamptz` | FK cascade; `status` DEFAULT `'visible'`, CHECK (`visible`, `hidden`, `removed`); `updated_at` DEFAULT `now()` |
| `watch_history` | `id`, `user_id uuid`, `channel_id text`, `watched_at timestamptz` | FK cascade; `watched_at` DEFAULT `now()` (mantém o registro mais recente na reconciliação, ADR-003) |
| `playlists` | `id`, `user_id uuid`, `name text`, `visibility text`, `created_at timestamptz` | FK cascade; `visibility` DEFAULT `'private'`, CHECK (`private`, `public`) |
| `playlist_channels` | `id`, `playlist_id uuid`, `channel_id text`, `position integer` | FK `playlists(id) ON DELETE CASCADE`; UNIQUE (`playlist_id`, `channel_id`); `position` DEFAULT `0` |
| `reports` | `id`, `user_id uuid`, `target_type text`, `target_id text`, `reason text`, `description text`, `status text`, `created_at timestamptz` | FK cascade; `status` DEFAULT `'open'`; UNIQUE (`user_id`, `target_type`, `target_id`) — uma denúncia por alvo/usuário (ADR-004) |
| `moderation_log` | `id`, `admin_id uuid`, `target_type text`, `target_id text`, `action text`, `created_at timestamptz` | Registro auditorável da ação administrativa; `admin_id` é o autor (`auth.users.id`) |

`target_type` em `reports`/`moderation_log` é texto livre (`channel`, `stream`,
`comment`, etc.); `target_id` é o identificador do alvo como `text`, para
acomodar tanto `channel_id` quanto `id` de comentário.

### Índices

- `user_id` em todas as tabelas de usuário.
- `channel_id` em `favorites`, `ratings`, `comments`, `watch_history` e
  `playlist_channels`.
- `watched_at DESC` em `watch_history` ("continuar assistindo").
- `status` em `comments` e `reports` (filtro de visibilidade/fila).
- `playlist_id` em `playlist_channels`; `admin_id` em `moderation_log`.

As constraints `UNIQUE` já criam índices compostos para
(`user_id`, `channel_id`) e (`playlist_id`, `channel_id`).

## Trigger de perfil

`on_auth_user_created` (AFTER INSERT em `auth.users`) chama
`public.handle_new_user()` com `SECURITY DEFINER` e preenche
`profiles(id, username, display_name)` a partir de
`NEW.raw_user_meta_data` (`username`, `display_name`; aceita `user_name`,
`full_name` e `name` como alternativas). Se `username` colidir, o sufixo com
o uuid é acrescentado. Perfis não são criados pelo cliente: não existe
policy de `INSERT` em `profiles`.

`guard_profile_fields()` (BEFORE UPDATE) impede que um cliente altere `id`,
`role` ou `created_at`. Apenas `postgres`/`supabase_auth_admin`/`service_role`
podem fazê-lo — na prática, a atribuição de `admin` ocorre no Supabase
Dashboard (ADR-004).

## Row Level Security

RLS está **habilitado nas 9 tabelas**. A verificação de administrador usa
`public.is_admin()` (`SECURITY DEFINER`), que consulta `role = 'admin'` em
`profiles` para `auth.uid()`; isso evita confiar em claim forjável no JWT.

| Tabela | Leitura | Escrita |
|---|---|---|
| `profiles` | Pública (`USING true`, anon + authenticated) | `UPDATE`/`DELETE` somente quando `id = auth.uid()`; `INSERT` apenas via trigger |
| `favorites` | Dono (`user_id = auth.uid()`) | `ALL` do dono |
| `ratings` | Público para leitura; dono para escrita | `SELECT` aberta (média/contagem, ADR-007) + `ALL` do dono |
| `watch_history` | Dono | `ALL` do dono |
| `playlists` | Dono | `ALL` do dono |
| `playlist_channels` | Dono da playlist via `EXISTS` em `playlists` | `ALL` com a mesma checagem |
| `comments` | Pública quando `status = 'visible'`; autor vê os próprios mesmo ocultos | Autor: `INSERT` (sempre `visible`), `UPDATE`/`DELETE` dos próprios; admin: `ALL` |
| `reports` | Próprios ou admin | `INSERT` por autenticado (sempre `status = 'open'`); `UPDATE` próprio ou admin; sem `DELETE` (registro de auditoria) |
| `moderation_log` | Admin | `ALL` de admin via cliente; escrita automática/manual pelas funções `SECURITY DEFINER` da 0002 (e operacional via `service_role` em Edge Function) |

Detalhes que valem registro:

- As policies `FOR ALL` têm `USING` **e** `WITH CHECK`, para impedir que o
  cliente transfira uma linha para outro `user_id` no `UPDATE`.
- Visibilidade pública de comentários é controlada por `status`; a regra
  automática de 3 denúncias e a reversão administrativa rodam no banco, via
  trigger/funções `SECURITY DEFINER` da migration 0002 (detalhes abaixo).
- Como `service_role`, `postgres` e as funções `SECURITY DEFINER` ignoram/bypassam
  RLS, a moderação e a manutenção não dependem de policies de cliente.

## RPCs de descoberta (ADR-007)

Rankings calculados no servidor. Retornam somente `channel_id` e números
agregados — nunca `user_id`, e-mail ou histórico individual (sem PII). As
funções são `STABLE SECURITY DEFINER` com `SET search_path = public`: elas
contam linhas protegidas por RLS e expõem apenas o agregado público.

| RPC (assinatura exata) | Retorno | Regra |
|---|---|---|
| `public.get_popular_channels(p_limit integer DEFAULT 20)` | `TABLE (channel_id text, plays bigint)` | `count(*)` de `watch_history` agrupado por `channel_id`; ordenado por `plays DESC` |
| `public.get_top_rated_channels(p_limit integer DEFAULT 20)` | `TABLE (channel_id text, average numeric, ratings_count bigint)` | `avg(score)` e `count(*)` de `ratings` agrupados por `channel_id`; `HAVING count(*) >= 1`; ordenado por `average DESC, ratings_count DESC` |

`p_limit` é limitado ao intervalo 1..100 (`least(greatest(p_limit, 1), 100)`)
nas duas funções; o padrão é 20. Ambas têm `GRANT EXECUTE` para `anon` e
`authenticated` (com `REVOKE ALL ... FROM PUBLIC`), e PostgREST expõe o
argumento com o nome `p_limit`.

Chamada no Flutter (cliente Supabase Dart):

```dart
final popular = await client.rpc('get_popular_channels', {'p_limit': 20});
final topRated = await client.rpc('get_top_rated_channels', {'p_limit': 20});
```

Cada linha de `popular` tem `channel_id` (`text`) e `plays` (`bigint`); cada
linha de `topRated` tem `channel_id`, `average` (`numeric`) e `ratings_count`
(`bigint`). O `channel_id` retornado é o ID canônico do catálogo — a UI faz o
join com o `manifest.json`/chunks localmente (ADR-001/ADR-002).

## Moderação automática (ADR-004)

- Trigger `auto_hide_comment_after_reports`: `AFTER INSERT ON public.reports`,
  `FOR EACH ROW`, chama `public.auto_hide_comment_after_reports()`
  (`SECURITY DEFINER`, `SET search_path = public`).
- Atua somente quando `target_type = 'comment'`. Conta as denúncias com o mesmo
  `target_id` e `status = 'open'`; com **3 ou mais**, atualiza
  `comments.status = 'hidden'` **apenas se o comentário estiver `'visible'`**
  (e `updated_at = now()`) e grava em `moderation_log` com `admin_id = NULL`,
  `action = 'auto_hide_after_3_reports'`, `target_type = 'comment'`,
  `target_id` = id do comentário e `created_at = now()`.
- A condição `status = 'visible'` evita logs duplicados nas denúncias seguintes
  (4ª, 5ª...) e não sobrescreve uma decisão manual (`'removed'`).
- `reports.target_id` é `text`: valores que não são UUID são ignorados, sem
  abortar o `INSERT` da denúncia.

Reversão/ajuste manual — somente administradores:

| RPC (assinatura exata) | Retorno | Efeito |
|---|---|---|
| `public.set_comment_status(p_comment_id uuid, p_status text)` | `void` | Atualiza `comments.status` e `updated_at`; grava `moderation_log` com `admin_id = auth.uid()` e `action = 'manual_' || p_status` |

- Lança exceção `42501` se `public.is_admin()` for falso, `22023` se
  `p_status` não for `visible` | `hidden` | `removed`, e `P0002` se o comentário
  não existir. `GRANT EXECUTE` apenas a `authenticated`.
- Chamada no Flutter:

  ```dart
  await client.rpc('set_comment_status', {
    'p_comment_id': commentId, // uuid
    'p_status': 'visible',     // reversão do ocultamento automático
  });
  ```

- Nenhuma chave privilegiada é distribuída ao app: a ação usa
  `SECURITY DEFINER` e a autoria registrada vem de `auth.uid()` da sessão
  (ADR-004/ADR-008).

## Papéis, grants e chaves

- `anon`: `USAGE` em `public` + `SELECT` em `profiles`, `comments` e `ratings`
  (apenas linhas visíveis, por RLS). O `GRANT SELECT` em `ratings` é necessário
  mesmo com a policy pública — sem ele o PostgREST retorna 42501.
- `authenticated`: `USAGE` + `SELECT/INSERT/UPDATE/DELETE` nas tabelas do
  usuário; `SELECT` em `moderation_log` (filtrado por RLS).
- `service_role`: `INSERT/SELECT` em `moderation_log`; usado **somente** em
  Edge Functions.
- Funções auxiliares têm `EXECUTE` restrito: `is_admin()` para
  `anon`/`authenticated`, `handle_new_user()` para `supabase_auth_admin`.
- RPCs de ranking (`get_popular_channels`, `get_top_rated_channels`):
  `EXECUTE` para `anon`/`authenticated`. `set_comment_status`: `EXECUTE` apenas
  para `authenticated` (com checagem extra de `is_admin()`). As funções de
  trigger (`handle_new_user`, `auto_hide_comment_after_reports`) não são
  acessíveis ao cliente.

> **A chave `service_role` nunca vai para o aplicativo Flutter.** O app usa
> apenas a chave publicável/anon e a sessão do usuário autenticado. Nenhuma
> operação administrativa (troca de `role`, ocultar comentário, escrever log)
> é feita com chave privilegiada embarcada — ADR-004 e ADR-008.

## Contrato com o código Dart

O cliente Flutter espera **exatamente** estes nomes de colunas — não renomear
sem atualizar o código correspondente:

- `id`, `user_id`, `channel_id`, `created_at`, `updated_at`, `watched_at`.
- `profiles`: `username`, `display_name`, `avatar_url`, `role`.
- `ratings.score`: `integer` de 1 a 5 (uma avaliação por usuário/canal).
- `comments.status`: `visible` | `hidden` | `removed`.
- `playlists.visibility`: `private` | `public`.
- `playlist_channels.position`: `integer`.
- `reports`: `target_type`, `target_id`, `reason`, `description`, `status`.
- `moderation_log`: `admin_id`, `target_type`, `target_id`, `action`.

`channel_id` é `text` (não uuid) e deve ser o ID canônico do catálogo.
Timestamps são `timestamptz`; a reconciliação de ADR-003 usa
`watched_at`/`created_at` para favoritos e histórico e `updated_at` para
avaliações (last-write-wins).

Contrato das RPCs (não renomear argumentos nem colunas retornadas):

- `get_popular_channels(p_limit)` → lista de `{channel_id, plays}`.
- `get_top_rated_channels(p_limit)` → lista de `{channel_id, average, ratings_count}`.
- `set_comment_status(p_comment_id, p_status)` → `void`; `p_comment_id` é uuid
  e `p_status` é `visible` | `hidden` | `removed`.

## Referências

- Plano de implementação, seções 4.1–4.3, Fase 5 e Fase 6 (itens 6.1 e 6.7).
- ADR-003 — Offline-first e reconciliação.
- ADR-004 — Moderação mínima no MVP.
- ADR-007 — Telemetria, popularidade e privacidade.
- ADR-008 — Conformidade legal e publicação.
