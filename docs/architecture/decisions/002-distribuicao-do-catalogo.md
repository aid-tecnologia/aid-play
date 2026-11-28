# ADR-002 — Distribuição e cache do catálogo

**Status:** Aceito (28/11/2026)

## Contexto

O IPTV-org contém milhares de canais e streams. Baixar tudo no app é caro em banda, memória e tempo de inicialização; o GitHub pode falhar; streams ficam inválidos com o tempo.

## Decisão

- O GitHub Actions gera um `manifest.json` com `version` (data/commit), `generated_at`, `checksums` e a lista de chunks disponíveis.
- Os dados são divididos em **chunks por país/categoria** (por exemplo `channels/br.json`, `streams/br.json`), publicados compactados (gzip).
- O aplicativo:
  1. baixa o manifest;
  2. compara com a versão em cache e baixa apenas os chunks de interesse;
  3. valida checksum;
  4. persiste em SQLite e consulta com índices e paginação local;
  5. usa o cache em caso de falha de rede e permite reversão para a versão anterior.
- Cada stream já chega ao app com `active` e `last_checked`, produzidos pelo importador. A validação estrutural e a marcação inicial de disponibilidade ocorrem na **Fase 1**; a Fase 7 apenas refina o monitoramento com amostragem e rate limit.
- Falhas de reprodução reportadas pelo app (ADR-005) atualizam `last_failure` e alimentam a curadoria do catálogo.

## Consequências

- Transferência inicial pequena e navegação sem depender da rede.
- Mais complexidade: versionamento, checksum, invalidação seletiva e rollback.
- A curadoria de streams passa a ser um processo contínuo, não uma etapa única.

## Alternativas consideradas

- **JSON único:** simples, mas carrega milhares de registros e não é paginável.
- **API própria/Spring Boot:** custo e infraestrutura permanentes, contrários ao MVP.
- **Supabase como catálogo:** mistura catálogo com dados comunitários, contrariando a diretriz de separação.
