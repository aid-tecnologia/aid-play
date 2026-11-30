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

## Atualização (30/11/2026) — identidade das fontes

O IPTV-org usa o mesmo `id` para fontes diferentes de um canal (ex.:
`ESPN.br@SD` em duas URLs). Com `id` como `PRIMARY KEY` no SQLite, a segunda
fonte sobrescrevia a primeira e o player ficava sem alternativa — no ESPN,
sobrevivia exatamente a URL fora do ar.

Decisão: o importador desambigua ids repetidos com um sufixo curto do hash da
URL, e o banco do app passa a usar chave composta `(channel_id, id, url)`
(migração v2, que também invalida `manifest_version` para forçar re-sync e
recuperar as fontes perdidas). Testes: `test_importer.py` e
`app/test/features/catalog/catalog_stream_identity_test.dart`.

**Atualização 2 (30/11/2026) — retorno do monitoramento:** o importador passa a
ler `catalog/reports/invalid-streams.json` (`--invalid-streams`) e remover
streams com falha **permanente** (`http_error`, `invalid_playlist`). Timeouts e
erros de rede não são removidos, pois podem ser transitórios. O job de saúde
continua gerando o relatório sem alterar chunks; o efeito aparece na próxima
regeneração do catálogo, e o app já aplica regra equivalente localmente (migração
v3) aos chunks publicados antes da mudança.

**Atualização 3 (30/11/2026) — saúde das fontes no app:** uma auditoria completa
(16.973 URLs) encontrou 5.751 falhas e substituiu o relatório amostrado. O app
agora busca `catalog/reports/invalid-streams.json` em cada sync, persiste as
falhas na tabela `stream_health` (migração v5) e mantém `active = 1` nos canais que têm
**pelo menos uma fonte sem falha permanente e sem geobloqueio** (migrações v6/v7:
`timeout`/`network_error` não desqualificam, pois fontes lentas ainda reproduzem). Canais sem
fonte boa não são excluídos do catálogo: aparecem nas listagens com o selo
**SEM FONTE** e o botão de reprodução desabilitado; fontes mortas em canais com
alternativa são removidas pelo importador na próxima geração. URL que volta a
funcionar sai do relatório, o selo desaparece e o canal volta a reproduzir sem
intervenção; canais novos entram com a nova versão do manifest. A lista curada
`catalog/curation/blocked-streams.json` continua sendo usada pelo importador
(`--blocked-streams`) e mesclada ao relatório.
