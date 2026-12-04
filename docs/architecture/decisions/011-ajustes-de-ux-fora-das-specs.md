# ADR-011 — Ajustes de UX além dos protótipos

**Status:** Aceito (04/12/2026)

## Contexto

Os 18 `code.html` em `specs/` são protótipos estáticos e não cobrem alguns comportamentos que só apareceram na validação no aparelho. Quatro pontos motivaram mudanças **fora das specs**:

1. O hero da Home usa a logo porque o catálogo não tem thumbnails, deixando o destaque "Ao vivo agora" visualmente vazio.
2. As pills de categoria/país dentro da lista empilhavam uma nova tela (`context.push`) a cada toque, em vez de refiltrar a própria lista.
3. No Explorar não era possível voltar ao filtro "Todos"; o ícone de busca aparecia duas vezes (AppBar e campo) e a lista parava nos 20 primeiros itens.
4. "Detalhes do canal" e "Player ao vivo" eram telas separadas, exigindo um toque extra para assistir.

## Decisão

- **Hero da Home com prévia ao vivo.** A Home reproduz, **sem áudio**, a prévia de um **único** destaque (o card centralizado), liberando o stream ao sair da Home ou ao rolar. Em falha, volta para a logo. Requer controle de volume na porta do player (`VideoPlayerPort`).
- **Filtro no lugar, sem empilhar rotas.** `ChannelListScreen` refiltra em memória (categoria/país/idioma), com opção "Todos" e reset de paginação. O parâmetro de rota continua definindo o filtro inicial (deep-link `/category/:id`, `/country/:code`).
- **Explorar mais coerente.** Corrigir o reset de filtros para permitir "Todos"; manter o ícone de busca da AppBar **apenas na Home** (o Explorar usa a lupa do próprio campo); e carregar itens por **rolagem infinita** em vez de parar em 20.
- **Tela única de canal.** "Detalhes do canal" e "Player ao vivo" viram uma tela só: player no topo com **autoplay** ao abrir (quando há fonte), detalhes abaixo. A rota `/player/:id` passa a **redirecionar** para `/channel/:id`. *(Ajuste em 04/12/2026: o play, inicialmente "por toque", passou a automático a pedido da validação.)*

## Consequências

- Divergência intencional e documentada em relação aos protótipos; `ui-fidelity.md` e `pixel-perfect-audit.md` passam a registrar isso como decisão, não como pendência.
- Custo de reprodução controlado: apenas um stream de prévia por vez, mudo e liberado fora de foco — evita sobrecarga em aparelhos fracos (ver `device-matrix.md`).
- Com autoplay, abrir a tela de um canal volta a gravar no histórico; sem fonte, nada é gravado.
- Deep-links antigos para `/player/:id` continuam funcionando via redirecionamento.

## Alternativas consideradas

- **Nenhuma prévia no hero (ficar na logo):** fiel ao protótipo, mas o destaque continua visualmente vazio.
- **Prévia com áudio ou em todos os cards:** mais imersivo, porém pesado e sujeito a áudio concorrente.
- **Filtro via nova rota (`replace`) em vez de estado local:** mantém a URL sincronizada, mas reempilha/histórico e adiciona rebuild desnecessário para uma consulta local.
- **Manter as duas telas de canal:** menos risco, porém mantém o toque extra que motivou o pedido.
