# Curadoria do catálogo

Arquivos editados à mão que o importador aplica em toda geração. Nada aqui é
gerado: mudanças só entram no catálogo após rodar o importador
(`catalog/importer/README.md`).

## `blocked-streams.json` — remoção

Lista simples de URLs que devem sair do catálogo (mortas, piratas, fora de
política). Formato:

```json
["https://exemplo.com.br/stream.m3u8"]
```

## `custom-streams.json` — adição (ADR-010)

Streams próprios/obtidos junto às emissoras, agregados ao catálogo sem
depender do ciclo de revisão do IPTV-org. Formato:

```json
[
  {
    "channelId": "TVCidadeVerde.br",
    "name": "TV Cidade Verde (1080p)",
    "url": "https://exemplo.com.br/cverde/index.m3u8"
  }
]
```

| Campo | Obrigatório | Observação |
|---|---|---|
| `channelId` | sim | ID canônico de `channels.csv` do IPTV-org (ADR-001). Canal inexistente é rejeitado (`custom_unknown_channel`). |
| `url` | sim | `http(s)`; duplicata de fonte já aceita é descartada (`custom_duplicate`). |
| `name` | não | Padrão: o próprio `channelId`. Convenção: `Nome (qualidade)`. |
| `feed` | não | Padrão: `main`. |
| `format` | não | Padrão: `hls` quando a URL contém `.m3u8`. |

Regras que valem para os dois arquivos:

- O canal referenciado precisa existir no IPTV-org; **canal novo começa por
  upstream** (abaixo), porque o ID canônico e os metadados vêm de lá.
- Canal `closed` upstream permanece inativo mesmo com stream curado.
- Streams curados não são suprimidos por `reports/invalid-streams.json`
  (essa lista vale para fontes do upstream), mas são monitorados pelo
  subcomando `health` — URL curada com falha permanente deve ser corrigida
  ou removida daqui.
- Antes de adicionar, verifique a URL (status HTTP 200 e playlist HLS
  válida) e anote a resolução real no `name`.

## Caminho preferencial: PR no IPTV-org

A curadoria local é o caminho rápido; o definitivo é contribuir de volta:

1. **Canal ainda não existe:** PR em [`iptv-org/database`](https://github.com/iptv-org/database)
   adicionando uma linha em `channels.csv` (nome, país `BR`, categorias,
   website) — isso cria o `channelId` canônico.
2. **Canal existe, falta stream:** PR em [`iptv-org/iptv`](https://github.com/iptv-org/iptv)
   adicionando o bloco em `streams/br.m3u`:

   ```
   #EXTINF:-1 tvg-id="TVCidadeVerde.br",TV Cidade Verde (1080p)
   https://exemplo.com.br/cverde/index.m3u8
   ```

O guia de contribuição de cada repositório descreve o template de PR e os
critérios de aceitação (fonte estável, sem geobloqueio, sem marca registrada
na URL). Aceito o PR, a entrada equivalente em `custom-streams.json` vira
redundante: o importador a deduplica sozinho e ela pode ser removida.
