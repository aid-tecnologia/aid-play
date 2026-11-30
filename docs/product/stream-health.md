# Monitoramento de streams

> **Execução real em 29/11/2026:** amostragem de 2 streams por país (181 países, 346 URLs distintas) com timeout 8 s e delay 0,2 s: **112 OK, 234 falhas** (135 `network_error`, 60 `timeout`, 37 `http_error`, 2 `invalid_playlist`). A alta taxa de falha é esperada em catálogos IPTV públicos e reforça a importância do fallback do player (ADR-005) e da curadoria contínua. Relatórios em `catalog/reports/`.


Documento do monitoramento periódico de disponibilidade dos streams do catálogo (Fase 7, atividades 7.1–7.3). Implementação: `catalog/importer/catalog_importer/health.py`. Decisões relacionadas: [ADR-002](../architecture/decisions/002-distribuicao-do-catalogo.md) (distribuição/`active`/`lastChecked`) e [ADR-007](../architecture/decisions/007-telemetria-e-popularidade.md) (telemetria sem PII).

## Como executar

A partir de `catalog/importer` (Python 3.11, apenas biblioteca padrão):

```bash
cd catalog/importer

# Amostragem padrão: 5 streams por país, timeout 8 s, pausa 0,25 s entre requests
python3 -m catalog_importer.cli health \
  --input-dir ../generated \
  --output ../reports \
  --sample 5 \
  --timeout 8 \
  --delay 0.25

# Todos os streams
python3 -m catalog_importer.cli health \
  --input-dir ../generated \
  --output ../reports \
  --all

# Ajuda do subcomando
python3 -m catalog_importer.cli health --help
```

O comando antigo continua intacto: sem o subcomando `health`, `python3 -m catalog_importer.cli ...` executa o importador normal.

O job `.github/workflows/stream-health.yml` roda diariamente (05:23 UTC) e também por `workflow_dispatch`, com os mesmos parâmetros da amostragem padrão.

### O que o monitoramento faz

1. Lê `catalog/generated/manifest.json` (texto) e os chunks `streams/<cc>.json.gz` (gzip + JSON) listados no manifest.
2. Ordena os streams de cada país por URL e seleciona até `--sample` deles (`--all` desativa o limite). URLs repetidas em países diferentes ou dentro do mesmo país são verificadas **uma única vez** por execução.
3. Faz um GET com `Range: bytes=0-1023`, `User-Agent: aid-play-stream-health/1.0` e timeout por request. Servidores podem ignorar o `Range`; a leitura é limitada a 4 KiB.
4. Classifica cada URL:
   - `ok` — HTTP 2xx e, para playlists (`format: hls`/`m3u`/`m3u8` ou URL terminada em `.m3u8`/`.m3u`), o corpo contém `#EXTM3U`;
   - `http_error` — status fora de 2xx (o código é registrado no resumo);
   - `timeout` — tempo esgotado, inclusive `URLError` cuja causa é timeout;
   - `network_error` — falha de rede, protocolo não HTTP(S) ou erro inesperado de I/O;
   - `invalid_playlist` — HTTP 2xx, mas o corpo de uma playlist não contém `#EXTM3U`.
5. Grava os dois relatórios em `--output` (`catalog/reports` por padrão).

**O monitoramento nunca reescreve chunks nem o manifest** — isso evita churn de versão/checksum. Desde 30/11/2026, porém, o importador normal consome `catalog/reports/invalid-streams.json` (padrão em `--invalid-streams`) e **descarta apenas falhas permanentes** (`http_error`, `invalid_playlist`); `timeout` e `network_error` são mantidos por poderem ser transitórios. Canais que ficam sem nenhuma fonte após o filtro são marcados como inativos na regeneração seguinte (workflow `catalog.yml`). O app também desativa localmente canais sem fonte reproduzível (migração v3 do SQLite).

Em 30/11/2026 foi executada uma auditoria completa (16.973 URLs, curl paralelo, timeout 8 s): **11.222 OK e 5.751 falhas** (2.979 `http_error`, 1.504 `timeout`, 1.112 `network_error`, 156 `invalid_playlist`). O relatório `invalid-streams.json` publicado passou a conter esse retrato completo, mais a lista curada `catalog/curation/blocked-streams.json` (consumida pelo importador via `--blocked-streams`).

O app busca `catalog/reports/invalid-streams.json` em **cada sincronização**, grava na tabela `stream_health` (migração v5) e recalcula `active`. **Só falhas permanentes desqualificam uma fonte**: `http_error`, `invalid_playlist` e a lista curada. `timeout`/`network_error` são mantidos (migração v7) porque fontes lentas ainda podem reproduzir — foi o caso de `GloboNews`, que respondeu HTTP 200 em ~8 s e foi classificado como timeout na auditoria. Canais com pelo menos uma fonte válida ficam `active = 1` (migração v6). **Nenhum canal é removido da busca**: os sem fonte válida (ex.: `AWTV.br`, `SporTV2.br`) continuam listados com o selo **SEM FONTE**, o botão desabilitado e a seção "Transmissões" substituída por "Nenhuma fonte disponível" (evita exibir fontes que não devem ser reproduzidas). Consequências:
- se uma URL voltar a funcionar e sair do relatório, o selo desaparece e o canal volta a ser reproduzível automaticamente na sincronização seguinte;
- canais novos entram quando a versão do manifest muda (workflow diário).

A auditoria é um retrato: `timeout`/`network_error` podem ser transitórios e saem do relatório na próxima execução do job de saúde.

## Formato dos relatórios

### `catalog/reports/stream-health.json`

Resumo da execução (JSON com chaves ordenadas e newline final):

```json
{
  "byCountry": {"br": {"failures": 1, "ok": 4, "total": 5}},
  "failures": 3,
  "generatedAt": "2026-11-29T05:23:41Z",
  "httpStatuses": {"404": 2, "503": 1},
  "limits": {"delaySeconds": 0.25, "timeoutSeconds": 8.0},
  "ok": 12,
  "reasons": {
    "http_error": 3,
    "invalid_playlist": 0,
    "network_error": 0,
    "timeout": 0
  },
  "sample": {"countries": 3, "mode": "sample", "perCountry": 5},
  "total": 15
}
```

| Campo | Significado |
|---|---|
| `generatedAt` | Timestamp UTC da geração do relatório. |
| `sample` | `mode` é `sample` ou `all`; `perCountry` é `null` em `--all`; `countries` é o nº de países com streams verificados. |
| `limits` | Timeout e pausa usados na execução. |
| `total` / `ok` / `failures` | Contagem de URLs **distintas** verificadas / com sucesso / com falha. |
| `reasons` | Falhas por motivo (`http_error`, `timeout`, `network_error`, `invalid_playlist`); zeros incluídos para facilitar diffs. |
| `httpStatuses` | Códigos HTTP não 2xx encontrados, agregados por status. |
| `byCountry` | Mesmas contagens por país do chunk de origem. |

### `catalog/reports/invalid-streams.json`

Array com uma entrada por URL com falha, ordenado por URL:

```json
[
  {
    "channelId": "Globo.br",
    "checkedAt": "2026-11-29T05:23:41Z",
    "reason": "http_error",
    "url": "https://example.invalid/globo/index.m3u8"
  }
]
```

| Campo | Significado |
|---|---|
| `url` | URL que falhou (dedup: aparece no máximo uma vez). |
| `channelId` | Canal do catálogo associado ao stream. |
| `reason` | Um dos quatro motivos de falha acima. |
| `checkedAt` | Timestamp UTC da verificação dessa URL. |

O status HTTP específico fica apenas em `httpStatuses` no resumo.

## Política de rate limit

- **Sequencial, sem paralelismo:** uma requisição por vez, com pausa mínima de `delay` segundos entre elas (padrão `0.25` ≈ 4 req/s no máximo).
- **Timeout por request:** `8` segundos por padrão; uma URL lenta não bloqueia as demais.
- **Amostragem determinística:** até 5 streams por país, ordenados por URL; `--all` verifica tudo e deve ser usado com cautela (milhares de URLs).
- **Dedup:** cada URL é consultada no máximo uma vez por run, mesmo que apareça em vários chunks.
- **Leitura limitada:** `Range: bytes=0-1023` e no máximo 4 KiB lidos; o job não baixa o stream inteiro.
- **Ajuste:** `--delay`/`--timeout` maiores reduzem carga nos provedores; `--sample` menor reduz o total de requests. Em caso de bloqueios ou 429, aumente o `delay` antes de usar `--all`.

## Privacidade e AGA

A AGA (telemetria agregada do app, ADR-007) registra **apenas** `channelId` (identificador público), o motivo da falha e contagens agregadas — **nunca a URL completa**, parâmetros de query ou tokens de URLs tokenizadas. Assim, um stream com `?token=...` não expõe esse segredo em eventos, painéis ou logs de reprodução.

Os dois relatórios acima ficam restritos ao repositório como artefatos internos de curadoria do catálogo; não são enviados ao app nem à telemetria, e não contêm `user_id`, e-mail ou histórico individual (ADR-007).

## Testes

```bash
cd catalog/importer
python3 -m unittest discover -s tests -v
```

Os testes usam `urlopen` falso e diretórios temporários; cobrem `ok`, `http_error`, `timeout`, `network_error`, `invalid_playlist`, dedup, amostragem determinística, `--all`, limites inválidos, o roteamento do subcomando e a garantia de que os chunks/manifest não são modificados.
