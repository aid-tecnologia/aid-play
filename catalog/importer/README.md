# Importador do catálogo IPTV-org

Implementado em Python 3.11 com biblioteca padrão. Gera `catalog/generated/` a partir das fontes oficiais do IPTV-org.

## Executar

```bash
cd catalog/importer

# Baixa as fontes se ausentes e gera o catálogo
python3 -m catalog_importer.cli --output ../generated

# Usa fontes já baixadas (sem rede)
python3 -m catalog_importer.cli \
  --input-dir /caminho/com/csvs/e/streams \
  --output ../generated \
  --no-fetch
```

O cache padrão fica em `catalog/importer/.cache/` (ignorado pelo Git).

## Testes

```bash
cd catalog/importer
python3 -m unittest discover -s tests -v
```

Os testes cobrem: validação de registros, bloqueio por DMCA/NSFW, rejeição de fontes `[Geo-blocked]` (ADR-008), descarte de URLs com falha permanente no relatório de saúde e da lista curada `curation/blocked-streams.json`, aliases, deduplicação de streams, desambiguação de ids repetidos, geração de manifest/chunks, determinismo da versão e checksums.

## Módulos

- `catalog_importer/parse.py` — leitura e validação (CSV + M3U)
- `catalog_importer/generate.py` — manifest, chunks gzip, checksums
- `catalog_importer/cli.py` — download das fontes e CLI

O schema de saída está em `docs/database/catalog-schema.md`.
