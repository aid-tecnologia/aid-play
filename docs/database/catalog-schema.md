# Schema do catálogo (IPTV-org)

## Fontes

| Fonte | Arquivos | Uso |
|---|---|---|
| [`iptv-org/database`](https://github.com/iptv-org/database) | `channels.csv`, `feeds.csv`, `logos.csv`, `countries.csv`, `languages.csv`, `categories.csv`, `blocklist.csv` | Metadados canônicos |
| [`iptv-org/iptv`](https://github.com/iptv-org/iptv) | `streams/*.m3u` | Streams ativos |
| Curadoria local | `catalog/curation/*.json` | Remoção (`blocked-streams.json`) e adição (`custom-streams.json`, ADR-010) de streams |

## Regras de importação

- `id` do canal = valor de `channels.csv`, imutável (ADR-001). Formato `Nome.CC`.
- `replaced_by` gera `aliases.json` (`antigo → canônico`); ciclos preservam o ID original.
- Canais em `blocklist.csv` (DMCA/NSFW) e com `is_nsfw=TRUE` são descartados (ADR-008).
- Canais encerrados são mantidos com `active=false` e `lastChecked=null`.
- Streams são aceitos apenas com URL `http(s)` e canal conhecido; duplicatas são removidas.
- Streams curados (`custom-streams.json`) seguem as mesmas restrições e são mesclados após os do upstream; canal `closed` permanece inativo (ADR-010).
- `active=true` exige pelo menos um stream válido; `lastChecked` recebe o timestamp da geração.

## Artefatos gerados (`catalog/generated/`)

| Arquivo | Conteúdo |
|---|---|
| `manifest.json` | Texto simples: `version`, `generatedAt`, `encoding`, `counts`, `chunks` e `checksums` |
| `channels/<cc>.json.gz` | Array de canais do país (`id`, `name`, `country`, `languages`, `categories`, `logo`, `active`, `lastChecked`, ...) |
| `streams/<cc>.json.gz` | Array de streams (`id`, `channelId`, `name`, `url`, `format`) |
| `countries.json.gz`, `languages.json.gz`, `categories.json.gz`, `logos.json.gz` | Tabelas de apoio |
| `aliases.json.gz` | Mapa `oldId → canonicalId` (ADR-001) |
| `streams.json.gz` | Índice de quantidade de streams por país |
| `validation-report.json.gz` | Contadores de aceitos/rejeitados e motivos |

Todos os arquivos, exceto `manifest.json`, são **gzip** com `mtime=0` (geração determinística). O checksum SHA-256 é calculado sobre os bytes compactados e conferido pelo aplicativo antes de descomprimir (ADR-002).

O aplicativo lê os artefatos em `https://raw.githubusercontent.com/aid-tecnologia/aid-play/main/catalog/generated`. Por isso o repositório precisa ser **público**: URLs `raw.githubusercontent.com` de repositórios privados retornam 404 sem autenticação, e nunca se deve embarcar um token no cliente.

## Versionamento

`version` = primeiros 16 caracteres do SHA-256 do payload canônico completo. Se as fontes não mudarem, a versão permanece a mesma e o aplicativo reaproveita o cache local.
