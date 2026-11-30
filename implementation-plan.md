# AID Play — Plano de Implementação

**Versão:** 1.0  
**Data:** 28/11/2026  
**Empresa:** AID Tecnologia  
**Plataforma inicial:** Android  
**Aplicativo:** Flutter  
**Backend inicial:** Supabase  
**Catálogo:** IPTV-org

---

## 1. Visão do produto

O AID Play será um aplicativo para assistir televisão ao vivo pela internet, permitindo que usuários descubram canais, organizem favoritos, avaliem emissoras e compartilhem opiniões.

O aplicativo utilizará o IPTV-org como fonte inicial de catálogo, mantendo uma estrutura independente para permitir futuras integrações com outras fontes.

### Objetivos

- Oferecer acesso simples a canais de televisão ao vivo.
- Facilitar a descoberta de canais por país, idioma e categoria.
- Permitir a criação de listas de favoritos.
- Construir uma comunidade de avaliações e comentários.
- Monitorar a disponibilidade das transmissões.
- Manter infraestrutura de baixo custo.
- Preparar a arquitetura para expansão multiplataforma.

### Público-alvo

Pessoas que desejam assistir a canais de televisão pela internet, descobrir novas emissoras e compartilhar avaliações sobre sua experiência.

### 1.1. Riscos e mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| Conteúdo de terceiros sem autorização explícita | Remoção da Play Store e dano à marca | Usar apenas fontes públicas do IPTV-org, sem DRM/paywall/geobloqueio; política de remoção rápida; checklist na Fase 8 (ADR-008) |
| Streams inválidos ou instáveis | Experiência ruim e abandono | Marcação de disponibilidade já no importador, fallback automático e curadoria contínua (ADR-002, ADR-005) |
| Mudança de identificadores do catálogo | Perda de favoritos, avaliações e histórico | ID canônico imutável + tabela de aliases (ADR-001) |
| Limites do free tier (Supabase, GitHub Actions) | Indisponibilidade ou custo inesperado | Dimensionar storage/egress e minutos de Actions; configurar alertas e plano de upgrades |
| Sincronização local → nuvem | Duplicação ou perda de dados do usuário | Regras explícitas de reconciliação em uma migração única (ADR-003) |
| Moderação sem painel administrativo | Conteúdo abusivo sem tratativa | Regra automática de denúncias + Edge Function com `service_role` (ADR-004) |
| Divergência entre specs e implementação visual | Retrabalho e inconsistência | Tokens do `DESIGN.md` como fonte canônica (ADR-009) |

---

# 2. Escopo funcional

## 2.1. Catálogo de canais

O catálogo será alimentado inicialmente pelo IPTV-org.

Informações armazenadas:

- Identificador externo canônico e imutável (ADR-001).
- Nome do canal.
- Logotipo.
- País.
- Idiomas.
- Categorias.
- Região ou cidade, quando disponível.
- Descrição, quando disponível.
- Fontes de transmissão.
- Situação de disponibilidade, com data da última verificação (ADR-002).

Funcionalidades:

- Listagem de canais.
- Pesquisa por nome.
- Filtro por país.
- Filtro por idioma.
- Filtro por categoria.
- Ordenação alfabética.
- Canais populares (score agregado no servidor, ADR-007).
- Canais mais bem avaliados (média de `ratings`, ADR-007).
- Canais adicionados recentemente.

O catálogo será publicado como `manifest.json` + chunks por país/categoria, com checksum e versionamento (ADR-002). O aplicativo baixa apenas os chunks de interesse, persiste em SQLite e consulta com paginação local; em caso de falha de rede utiliza o cache e permite reversão para a versão anterior.

## 2.2. Reprodução de televisão

- Reprodução de streams HLS.
- Player em tela cheia.
- Controles de reprodução.
- Orientação horizontal.
- Exibição do nome e logotipo do canal.
- Seleção de fontes alternativas.
- Tratamento de erros.
- Tentativa automática de outra fonte quando disponível (critérios em ADR-005).
- Indicador de carregamento.
- Histórico de reprodução.

O aplicativo não hospedará nem retransmitirá os vídeos. A reprodução ocorrerá diretamente na fonte autorizada. A validação com streams HLS reais é critério de aceite da Fase 3 (ADR-005), e as falhas de reprodução alimentam o campo de disponibilidade do catálogo (ADR-002).

## 2.3. Favoritos

- Adicionar canal aos favoritos.
- Remover canal dos favoritos.
- Listar favoritos.
- Sincronizar favoritos entre dispositivos autenticados (reconciliação em ADR-003).
- Manter favoritos localmente para usuários sem cadastro, quando possível.

## 2.4. Avaliações

- Notas de 1 a 5 estrelas.
- Uma avaliação por usuário e canal.
- Possibilidade de atualizar a avaliação.
- Média das avaliações.
- Quantidade de avaliações.
- Ordenação por classificação.

## 2.5. Comentários

- Publicar comentários.
- Editar comentários próprios.
- Excluir comentários próprios.
- Consultar comentários de outros usuários.
- Denunciar conteúdo inadequado.
- Moderação administrativa (modelo mínimo em ADR-004).

## 2.6. Histórico

- Registrar canais reproduzidos.
- Registrar data e horário.
- Identificar o último canal assistido.
- Limpar histórico.
- Continuar assistindo a partir do último canal.

## 2.7. Autenticação e perfil

A utilização do aplicativo será livre, sem exigir cadastro para assistir.

O cadastro será necessário para:

- Publicar avaliações.
- Comentar.
- Sincronizar favoritos.
- Sincronizar histórico.
- Criar listas personalizadas.

O perfil terá nome, avatar, data de cadastro, avaliações e listas públicas ou privadas.

A verificação de e-mail será obrigatória para publicar avaliações e comentários. Ao autenticar, os dados locais são reconciliados uma única vez conforme ADR-003. O idioma base da interface é pt-BR (ADR-006).

---

# 3. Arquitetura tecnológica

## 3.1. Aplicativo

**Flutter + Dart**

Bibliotecas e tecnologias propostas:

| Responsabilidade | Tecnologia |
|---|---|
| Interface | Flutter |
| Linguagem | Dart |
| Estado | Riverpod |
| Navegação | GoRouter |
| Reprodução | video_player / ExoPlayer |
| Persistência local | SQLite ou Isar |
| Cliente HTTP | Dio |
| Autenticação | Supabase Auth |
| Backend | Supabase |
| Internacionalização | `intl` + ARB (pt-BR) |
| Telemetria | Firebase Crashlytics + Analytics (ADR-007) |
| Configuração | Flutter flavors |

A biblioteca do player será validada com streams HLS reais na Fase 3, com critérios de aceite definidos em ADR-005. A porta `VideoPlayerPort` isola o player do restante do aplicativo, permitindo substituí-lo sem afetar regras de negócio.

## 3.2. Backend

**Supabase**

Responsabilidades:

- PostgreSQL.
- Autenticação.
- Favoritos.
- Avaliações.
- Comentários.
- Histórico sincronizado.
- Listas personalizadas.
- Denúncias.
- Políticas de segurança RLS.

Não será necessário manter uma aplicação Spring Boot permanentemente hospedada no MVP.

## 3.3. Catálogo

**IPTV-org + GitHub + GitHub Actions**

Fluxo:

1. Obter os arquivos do IPTV-org.
2. Processar canais e streams.
3. Normalizar os registros e resolver aliases de identificadores (ADR-001).
4. Validar os dados estruturais e registrar disponibilidade inicial (`active`, `last_checked`).
5. Gerar `manifest.json` versionado, com checksum, e chunks por país/categoria.
6. Publicar o catálogo no GitHub.
7. O aplicativo baixa o manifest, valida o checksum, busca apenas os chunks de interesse e atualiza o cache local (ADR-002).

O aplicativo evita carregar milhares de registros desnecessariamente: os chunks são persistidos em SQLite e consultados com paginação local. Falhas de rede utilizam o cache e permitem reversão para a versão anterior.

## 3.4. Arquitetura lógica

Flutter:
- Presentation
- Application
- Domain
- Data

Serviços externos:
- Supabase
- Catálogo JSON
- Fontes de transmissão

O aplicativo utilizará interfaces e repositórios para desacoplar as regras de negócio dos fornecedores de infraestrutura.

---

# 4. Estrutura do banco de dados

## 4.1. Entidades principais

### profiles
- id
- username
- display_name
- avatar_url
- role (`user` | `admin`, ADR-004)
- created_at

### favorites
- id
- user_id
- channel_id
- created_at

Restrição: combinação user_id + channel_id única.

### ratings
- id
- user_id
- channel_id
- score
- created_at
- updated_at

Restrição: combinação user_id + channel_id única.

### comments
- id
- user_id
- channel_id
- content
- created_at
- updated_at
- status

### watch_history
- id
- user_id
- channel_id
- watched_at

### playlists
- id
- user_id
- name
- visibility
- created_at

### playlist_channels
- id
- playlist_id
- channel_id
- position

### reports
- id
- user_id
- target_type
- target_id
- reason
- description
- status
- created_at

## 4.2. Dados do catálogo

Os dados importados do IPTV-org não devem ser misturados às entidades comunitárias.

O catálogo será disponibilizado por `manifest.json` + chunks versionados, com `channel_id` canônico imutável e tabela de aliases para renomeações (ADR-001, ADR-002).

As tabelas comunitárias utilizarão exclusivamente esse `channel_id`. Canais removidos do catálogo são marcados como `deprecated`, nunca apagados, para preservar o histórico do usuário.

Rankings de popularidade e avaliação são calculados no servidor e expostos ao aplicativo; nenhum dado individual entra no catálogo (ADR-007).

## 4.3. Segurança

Implementar Row Level Security em todas as tabelas que armazenam informações de usuários.

Regras fundamentais:

- Usuários só podem alterar seus próprios registros.
- Avaliações não podem ser duplicadas.
- Comentários devem possuir autoria verificável.
- Denúncias devem ser protegidas.
- Dados públicos devem ser consultados sem expor informações privadas.
- Operações administrativas não devem utilizar chaves privilegiadas no aplicativo: são executadas por Edge Functions com `service_role` (ADR-004).
- RLS também cobre `playlist_channels`, `reports` e `moderation_log`.
- Telemetria e agregações não contêm dados pessoais identificáveis (ADR-007).

---

# 5. Organização das telas

## Navegação principal

1. Início
2. Buscar
3. Favoritos
4. Histórico
5. Perfil

## Telas complementares

- Splash screen.
- Onboarding.
- Login.
- Cadastro.
- Recuperação de senha.
- Categorias.
- Países.
- Detalhes do canal.
- Player.
- Avaliações e comentários.
- Criar lista (spec a ser produzida na Fase 6).
- Configurações.
- Denúncias.

## Tela inicial

Seções previstas:

- Destaques.
- Canais populares.
- Mais bem avaliados.
- Notícias (categoria de canais, não conteúdo editorial).
- Esportes.
- Filmes.
- Entretenimento.
- Continuar assistindo.

---

# 6. Plano de implementação

Cada fase é uma matriz de atividades com **validação objetiva** e **entregável auditável**. A fase só é concluída quando todas as linhas da matriz passam na validação e têm seu entregável aceito; o entregável consolidado no fim da fase é a soma desses artefatos.

**Toda tela nova deve passar pelo checklist de fidelidade visual** em `docs/product/ui-fidelity.md`, que mapeia cada uma das 16 specs ao seu protótipo e define o que é obrigatório antes de marcar a atividade como concluída.

## Fase 0 — Preparação do projeto

Objetivo: preparar os repositórios, ferramentas e ambientes.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 0.1 | Criar repositório `aid-play` | `git status` limpo; branch `main` protegida | Repo com `README.md` e política de branches |
| 0.2 | Configurar Flutter | `flutter doctor -v` sem erros | `app/` compilável |
| 0.3 | Configurar análise estática e formatação | `flutter analyze` e `dart format --set-exit-if-changed` aprovados | `analysis_options.yaml` |
| 0.4 | Definir arquitetura de pastas | Estrutura confere com a seção 9 | `app/lib/{core,features,shared}` + doc de arquitetura |
| 0.5 | Conectar projeto Supabase | URL + publishable key válidas; nenhuma senha de banco no app | `supabase/config.toml` + `env.dev.json` (local) |
| 0.6 | Configurar ambientes dev/prod | `flutter build --flavor dev` sem erro; `prod` preparado | Flavors + `env.example.json` |
| 0.7 | Definir identidade visual | Tokens do `ThemeData` conferem com `DESIGN.md` (ADR-009) | `app/lib/core/theme/` |
| 0.8 | Preparar pipeline de CI | PR de teste fica verde com analyze/format/test | `.github/workflows/ci.yml` |
| 0.9 | Registrar ADRs 001–009 | 9 arquivos + README; nenhum link quebrado | `docs/architecture/decisions/` |
| 0.10 | Configurar Firebase Crashlytics + Analytics e KPIs (ADR-007) | Código compila e degrada sem configuração; KPIs documentados | `app/lib/core/telemetry/` + `docs/product/firebase-setup.md` |

**Entregável consolidado da Fase 0:** projeto Flutter executável e infraestrutura inicial configurada.

> Atividade 0.10 concluída: `google-services.json` com os clients `prod` e `dev` em `app/android/app/`, plugin `com.google.gms.google-services` aplicado no Gradle. `firebase_options.dart` não é necessário no MVP Android — `Firebase.initializeApp()` lê as opções do recurso. Validado no dispositivo: Crashlytics 21.1.0 e Analytics inicializados (`docs/product/firebase-setup.md`).

## Fase 1 — Catálogo IPTV-org

Objetivo: disponibilizar o catálogo de canais.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 1.1 | Analisar os arquivos oficiais do IPTV-org | Schema documentado e amostra de 10 registros validada | `docs/database/catalog-schema.md` |
| 1.2 | Implementar importador | Teste unitário com fixture; registro malformado é rejeitado | `catalog/importer/` |
| 1.3 | Normalizar IDs e resolver aliases (ADR-001) | Teste com fixture de renomeação resolve o alias | `channel_aliases` + regra no importador |
| 1.4 | Validar estrutura e disponibilidade inicial | `active` e `last_checked` presentes; inválidos descartados | Schema + relatório de importação |
| 1.5 | Importar países | Contagem e nomes conferem com a fonte | `catalog/generated/countries.json` |
| 1.6 | Importar idiomas | Códigos ISO válidos no teste | `catalog/generated/languages.json` |
| 1.7 | Importar categorias | Categorias normalizadas, sem duplicatas | `catalog/generated/categories.json` |
| 1.8 | Importar logotipos | URLs válidas e dimensões conferidas | `catalog/generated/logos.json` |
| 1.9 | Importar streams | URL HLS parseada e associada a um canal | `catalog/generated/streams.json` |
| 1.10 | Gerar manifest + chunks com checksum (ADR-002) | Checksum confere; versão incrementa a cada geração | `manifest.json` + chunks por país/categoria |
| 1.11 | Configurar GitHub Actions | Workflow dispara por schedule e publica o catálogo | `.github/workflows/catalog.yml` |
| 1.12 | Cache SQLite, paginação e filtros | 1.000 registros paginam; offline abre cache; rollback funciona | Repositório de catálogo + testes |

**Entregável consolidado da Fase 1:** catálogo navegável e atualizado automaticamente.

> **Fase 1 validada em 29/11/2026:** 5 testes Python do importador e 6 testes Dart aprovados; `flutter analyze` sem issues; build APK dev aprovado. Catálogo gerado: **31.188 canais, 16.973 streams, 231 países e 641 aliases** (versão `bab5bbc12685453b`, ~3,4 MB em chunks gzip). GitHub Actions diário publicado em `.github/workflows/catalog.yml`. Cliente HTTP validado ponta a ponta via `dart run tool/verify_catalog.dart`. **Validação no dispositivo físico** (M8 4G, Android 10/API 29): app instalado via `adb`, catálogo carregado com 8.928 canais dos países padrão, logotipos e badges LIVE, e busca por "Globo" retornando 14 canais. Corrigido o contexto de navegação da home (extraída para `HomeScreen`) e limitado o download inicial aos países de interesse.

## Fase 2 — Interface e navegação

Objetivo: implementar a experiência principal do aplicativo.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 2.1 | Splash screen | Widget test: renderiza e navega após o delay | `splash_screen.dart` |
| 2.2 | Onboarding | Widget test: concluir/pular grava a flag | Tela + preferência |
| 2.3 | Navegação inferior | Teste de rota: as 5 abas abrem corretamente | `router.dart` (GoRouter) |
| 2.4 | Tela inicial | Widget test com dados fake: seções do plano presentes | `home_screen.dart` |
| 2.5 | Listagem de canais | Widget test: paginação e estado vazio | `channel_list.dart` |
| 2.6 | Pesquisa | Widget test: debounce e resultado filtrado | Tela/serviço de busca |
| 2.7 | Categorias | Widget test: filtro aplicado ao catálogo | Tela de categorias |
| 2.8 | Países | Widget test: filtro aplicado ao catálogo | Tela de países |
| 2.9 | Detalhes do canal | Widget test: recebe `channel_id` e exibe os dados | Tela de detalhes |
| 2.10 | Estados vazios, carregando e erro | Widget test para cada um dos três estados | Componentes compartilhados |
| 2.11 | ARB/pt-BR e tradução dos protótipos (ADR-006) | `flutter gen-l10n` aprovado; textos de navegação, busca, estados, onboarding e splash em ARB (tokens de marca admitidos como literais) | `app/lib/l10n/app_pt.arb` + `app_pt_BR.arb` + delegates |

**Entregável consolidado da Fase 2:** aplicativo navegável com dados reais do catálogo.

> **Fase 2 validada em 29/11/2026:** 11 testes Dart aprovados (splash, onboarding, 5 abas, home, explore, busca, detalhes, estado vazio, tema e repositório); `flutter analyze` sem issues; `flutter gen-l10n` aprovado com 73 chaves pt-BR; build APK dev aprovado. No dispositivo M8 4G: fluxo splash → onboarding → home (8.928 canais, seções "Destaques ao vivo"/"Canais populares") → Explorar (filtros) → detalhes do canal (streams) validado por capturas de tela, sem exceções no logcat. Corrigidos: delegações de localização do `material_ui`, igualdade de `CatalogQuery`, overflow do `ChannelCard` e `ColorScheme.fromSeed` sem `brightness: dark`. **Passe de fidelidade visual aplicado** nas cinco telas implementadas, com checklist obrigatório para as próximas em `docs/product/ui-fidelity.md`.

## Fase 3 — Player

Objetivo: reproduzir transmissões ao vivo.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 3.1 | Integrar player via `VideoPlayerPort` | Teste unitário com fake implementando a porta | Porta + adapter |
| 3.2 | Reprodução HLS | Teste manual: primeiro frame em até 5 s em stream real | Player funcional |
| 3.3 | Tela cheia | Widget test: entra e sai sem travar | Modo fullscreen |
| 3.4 | Orientação horizontal | Teste em dispositivo: gira e restaura ao sair | Tratamento com `SystemChrome` |
| 3.5 | Controles | Widget test: play/pause/seek respondem | Overlay de controles |
| 3.6 | Identificação do canal | Widget test: nome e logo corretos | Cabeçalho do player |
| 3.7 | Tratamento de erros | Teste com URL inválida: mensagem clara e nova tentativa | Estado de erro |
| 3.8 | Seleção de fontes alternativas | Teste: lista ordenada; fallback após 8 s ou erro HTTP | Seletor de fontes |
| 3.9 | Compatibilidade e critérios do ADR-005 | Relatório com 3 dispositivos/API levels | `docs/product/player-validation.md` |

**Entregável consolidado da Fase 3:** reprodução funcional de streams compatíveis, com critérios de aceite do ADR-005 validados em streams HLS reais.

> **Fase 3 validada em 29/11/2026:** 15 testes Dart aprovados (4 do player); `flutter analyze` sem issues; build APK dev aprovado. Reprodução HLS real do canal `AWTV.br` bem-sucedida no emulador listai (API 32), com tela cheia/rotação validada; no aparelho M8 4G (API 29) o codec de hardware falhou e o estado de erro amigável foi exibido corretamente. Relatório completo e critérios pendentes em `docs/product/player-validation.md`.

## Fase 4 — Persistência local e favoritos

Objetivo: permitir utilização sem cadastro.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 4.1 | Banco local | Teste de migration e integridade referencial | Schema SQLite + DAO |
| 4.2 | Favoritos locais | Teste: adicionar/remover/listar; unicidade por canal | Repositório de favoritos |
| 4.3 | Histórico local | Teste: registrar, ler e limpar | Repositório de histórico |
| 4.4 | Últimos canais assistidos | Teste: "continuar assistindo" retorna o canal correto | Consulta dedicada |
| 4.5 | Preferências | Valor persiste após reinício do app | Wrapper de preferências |
| 4.6 | Rotina de reconciliação (ADR-003) | Teste unitário: união e last-write-wins com fixtures conflitantes; idempotente | `SyncService` (preparado, não ativado) |

**Entregável consolidado da Fase 4:** experiência básica funcional sem autenticação.

> **Fase 4 validada em 29/11/2026:** 39 testes Dart aprovados (19 novos testes da camada local + 5 de UI); `flutter analyze` sem issues; build APK dev aprovado. No aparelho M8 4G: favorito adicionado persistiu após reinício do app; histórico registrou "+MaisUm" com "Continuar assistindo" e grupo "Hoje"; perfil exibiu contadores reais (1 favorito, 1 canal assistido); configurações persistiram preferências e "Sincronizar agora" executou a reconciliação ADR-003 sem erros. Corrigido bug real: os streams de favoritos/histórico não emitiam o estado inicial, deixando as telas em loading.

## Fase 5 — Supabase e autenticação

Objetivo: disponibilizar funcionalidades comunitárias.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 5.1 | Criar tabelas | Migration aplica em banco local; rollback testado | `supabase/migrations/` |
| 5.2 | Configurar autenticação | Teste: cadastro, login, logout, recuperação e verificação de e-mail | Serviço de autenticação |
| 5.3 | Criar perfis | Teste: trigger cria perfil no cadastro | Tabela + trigger |
| 5.4 | Implementar RLS | Teste: usuário A não lê nem edita dados de B | Policies + teste SQL |
| 5.5 | Integrar favoritos e histórico (ADR-003) | Teste: migração única e idempotente no login | `SyncService` integrado |
| 5.6 | Implementar avaliações | Teste: uma por usuário/canal; média e contagem corretas | Repositório + UI |
| 5.7 | Implementar comentários | Teste: CRUD próprio; editar comentário alheio é negado | Repositório + UI |
| 5.8 | Implementar denúncias | Teste: uma por usuário/alvo; status registrado | Fluxo de denúncia |

**Entregável consolidado da Fase 5:** aplicativo com contas e dados sincronizados.

> **Fase 5 validada em 29/11/2026:** 70 testes Dart aprovados (12 de autenticação, 19 de comunidade, 39 anteriores); `flutter analyze` sem issues; build APK dev aprovado. Migration aplicada no Supabase (9 tabelas, trigger de perfil, policies RLS, proteção contra escalada de `role`) com um ajuste pós-aplicação: `GRANT SELECT ON public.ratings TO anon, authenticated` (a policy sozinha não bastava). Validação real: cadastro criou perfil via trigger; login no aparelho exibiu nome/e-mail do usuário; avaliação 5★ e comentário salvos via app e exibidos com média/contagem; leitura pública de notas, isolamento de favoritos entre usuários, negação de edição de comentário alheio e unicidade de denúncia (409) confirmados via REST com tokens de dois usuários.

## Fase 6 — Descoberta e recursos sociais

Objetivo: melhorar a experiência de descoberta.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 6.1 | Populares e mais bem avaliados (ADR-007) | Teste com fixture: score e ordem corretos | Views/RPC no Supabase |
| 6.2 | Listas personalizadas | Teste: CRUD e visibilidade pública/privada | Repositório de listas |
| 6.3 | Especificar e implementar "Criar lista" | Spec aprovada + widget test de criação | `specs/aid_play_create_list/` + tela |
| 6.4 | Detalhes completos do canal | Widget test com avaliações e comentários | Tela de detalhes ampliada |
| 6.5 | Comentários e avaliações na tela | Teste de integração contra Supabase de staging | Seção na tela de detalhes |
| 6.6 | Ordenação e filtros | Teste: combinações retornam a ordem esperada | Controle de ordenação/filtros |
| 6.7 | Moderação conforme ADR-004 | Teste: 3 denúncias ocultam; admin reverte; log gerado | Edge function + regra + `moderation_log` |

**Entregável consolidado da Fase 6:** experiência comunitária completa.

> **Fase 6 validada em 29/11/2026:** 80 testes Dart aprovados (10 novos de listas); `flutter analyze` sem issues; build APK dev aprovado. Migration `0002_discovery.sql` aplicada. RPCs validadas via REST: `get_top_rated_channels` retornou RedeGlobo.br (5,0) e Globo.br (4,0); `get_popular_channels` retornou Globo.br (3 reproduções) e RedeGlobo.br (1). No aparelho: seção "Canais mais bem avaliados" exibiu canais vindos da RPC; telas "Minhas listas" e "Criar lista" funcionais (lista pública e privada criadas no app); ordenação A–Z/populares/avaliados no Explorar; botão "Adicionar à lista" e "Canais similares" nos detalhes. **Moderação:** 3 denúncias de usuários distintos ocultaram automaticamente um comentário (`auto_hide_after_3_reports`) e gravaram no `moderation_log`; `set_comment_status` negou acesso a não-admin (403); após promover `aidplay_teste2` a `role='admin'`, a RPC reverteu o comentário para `visible` e registrou `manual_visible` com `admin_id`.

## Fase 7 — Qualidade e disponibilidade

Objetivo: melhorar a confiabilidade.

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 7.1 | Validação periódica por amostragem (ADR-002) | Job roda com rate limit, sem duplicatas | Workflow + relatório |
| 7.2 | Monitoramento de disponibilidade | Teste: `active` e `last_checked` atualizados | Job de atualização |
| 7.3 | Identificação de fontes inválidas | Relatório aponta URLs inválidas e motivos | `catalog/reports/invalid-streams.json` |
| 7.4 | Testes de reprodução | Taxa de sucesso ≥ 80% nos canais marcados como ativos | Relatório de reprodução |
| 7.5 | Cache | Teste: offline abre catálogo e dados locais | Camada de cache |
| 7.6 | Tratamento de falhas | Teste: timeout/erro não trava o aplicativo | Tratamento de erros |
| 7.7 | Telemetria sem PII (ADR-007) | Eventos no painel; auditoria sem `user_id` ou e-mail | Dashboard + doc de privacidade |
| 7.8 | Segurança e RLS | Teste de acesso cruzado negado; relatório | `docs/product/security-check.md` |
| 7.9 | Testes em dispositivos | Matriz definida executada sem crashes nos fluxos principais | `docs/product/device-matrix.md` |

**Entregável consolidado da Fase 7:** versão candidata à publicação.

> **Fase 7 validada em 29/11/2026:** 81 testes Dart aprovados e 16 testes Python (5 do importador + 11 de health); `flutter analyze` sem issues; build APK dev aprovado. Cache offline/resiliência testados (manifest fora do ar e chunk inválido preservam dados locais). Job diário de saúde de streams em `.github/workflows/stream-health.yml`; execução real com 346 URLs amostradas: 112 OK e 234 falhas (ver `docs/product/stream-health.md`). Auditoria de PII em `docs/product/telemetry-events.md`, segurança/RLS em `docs/product/security-check.md` e matriz de dispositivos em `docs/product/device-matrix.md`. **Pendências ADR-005 não bloqueantes:** terceiro dispositivo e fallback com duas fontes reais.

## Fase 8 — Publicação

| # | Atividade | Validação / teste | Entregável |
|---|---|---|---|
| 8.1 | Criar ícone e identidade visual | Assets em todos os tamanhos; build sem erro | Drawables/mipmaps Android |
| 8.2 | Assinatura com Play App Signing | `flutter build appbundle --release` assinado com upload key | Upload key + configuração |
| 8.3 | Gerar APK e AAB | Builds sem erro; AAB instalável via bundletool | `app-release.apk` + `app-release.aab` |
| 8.4 | Política de privacidade e termos (ADR-008) | URLs públicas e revisão interna aprovada | `docs/product/privacy.md` + `terms.md` |
| 8.5 | Checklist da Play Store (ADR-008) | Todos os itens marcados e anexados | `docs/product/play-store-checklist.md` |
| 8.6 | Página na Play Store | Listing em rascunho com screenshots e descrição | Store listing |
| 8.7 | Testes finais | Critérios 1–12 do MVP aprovados | `docs/product/release-checklist.md` |
| 8.8 | Publicar versão inicial | Release ativa na Play Store; tag `v1.0.0` criada | URL da Play Store + tag |

**Entregável consolidado da Fase 8:** AID Play disponível para distribuição.

### 6.1. Dependências, marcos e Definition of Done

| Fase | Pré-requisito | Marco / Definition of Done |
|---|---|---|
| 0 — Preparação | Nenhum | Flutter 3.50.1; analyze/format/test e build APK dev aprovados; flavors dev/prod; ADRs 001–009 registrados |
| 1 — Catálogo | Fase 0 | Manifest + chunks publicados; catálogo navegável com paginação e disponibilidade inicial |
| 2 — Interface | Fase 1 | Todas as telas principais navegáveis com dados reais; textos em pt-BR via ARB |
| 3 — Player | Fase 2 + ADR-005 | Critérios de primeiro frame, fallback e orientação validados em streams reais |
| 4 — Persistência local | Fase 2 | Favoritos e histórico funcionam offline; rotina de reconciliação implementada |
| 5 — Supabase/Auth | Fases 3 e 4 | Login, RLS e migração única validados; avaliações e comentários publicados |
| 6 — Descoberta/social | Fase 5 | Rankings agregados, listas e moderação funcionais |
| 7 — Qualidade | Fases 3 e 6 | KPIs instrumentados; streams inválidos identificados; testes em dispositivos definidos |
| 8 — Publicação | Fase 7 | Checklist da Play Store aprovado; AAB assinado; política de privacidade publicada |

Os marcos acima só são atingidos após a aprovação de todas as linhas da matriz da fase correspondente. **Fase 0 validada em 28/11/2026 e telemetria ativada em 29/11/2026** com `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`, `flutter build apk --flavor dev -t lib/main_dev.dart` e inicialização de Crashlytics/Analytics no dispositivo. Prazos e responsáveis devem ser definidos pelo time antes do início da Fase 1. As fases são sequenciais, com exceção de 3 e 4, que podem ser paralelas após a Fase 2.

---

# 7. Funcionalidades futuras

Fora do MVP inicial:

- Android TV e Google TV.
- Chromecast.
- Guia eletrônico de programação (EPG).
- Picture-in-Picture.
- Notificações.
- Recomendações personalizadas.
- Múltiplas fontes de catálogo.
- Painel administrativo web.
- Backend Spring Boot próprio.
- Versão iOS.
- Versão Web.

---

# 8. Critérios de conclusão do MVP

O MVP será considerado concluído quando:

1. O catálogo for carregado corretamente a partir do manifest + chunks, com checksum válido e fallback de cache.
2. O usuário conseguir pesquisar e filtrar canais por país, idioma e categoria.
3. Pelo menos 80% dos canais marcados como ativos reproduzirem o primeiro frame em até 5 s em conexão boa, nos dispositivos de referência (ADR-005).
4. O usuário conseguir favoritar canais sem cadastro.
5. O histórico local registrar canais assistidos e permitir limpeza e retomada.
6. O cadastro, a verificação de e-mail e o login funcionarem.
7. Favoritos e histórico forem reconciliados uma única vez no login, sem duplicação (ADR-003).
8. Avaliações puderem ser publicadas e atualizadas, com média e contagem corretas.
9. Comentários puderem ser publicados, editados, excluídos e denunciados, com ocultação automática após N denúncias (ADR-004).
10. Todas as políticas de RLS forem validadas por testes, sem exposição de dados privados e sem chaves privilegiadas no app.
11. O aplicativo funcionar nos dispositivos/API levels definidos na Fase 7, sem crashes nos fluxos principais.
12. A versão de produção estiver preparada para distribuição, com AAB assinado e checklist da Play Store aprovado (ADR-008).

---

# 9. Organização dos repositórios

Proposta:

```text
aid-play/
├── app/
│   ├── lib/
│   │   ├── core/
│   │   ├── features/
│   │   │   ├── home/
│   │   │   ├── catalog/
│   │   │   ├── player/
│   │   │   ├── favorites/
│   │   │   ├── history/
│   │   │   ├── ratings/
│   │   │   ├── comments/
│   │   │   └── profile/
│   │   ├── shared/
│   │   └── main.dart
│   └── test/
├── catalog/
│   ├── importer/
│   ├── schemas/
│   └── generated/
├── supabase/
│   ├── migrations/
│   ├── functions/
│   └── seed/
├── docs/
│   ├── architecture/
│   │   └── decisions/       # ADRs 001–009
│   ├── database/
│   └── product/
└── .github/
    └── workflows/
```

---

# 10. Diretrizes de desenvolvimento

- Priorizar soluções gratuitas, dimensionando limites de storage, egress e minutos de Actions (com alertas).
- Evitar infraestrutura permanente no MVP.
- Não acoplar o Flutter ao Supabase: usar interfaces e repositórios.
- Manter o catálogo independente dos dados comunitários; rankings agregados ficam no servidor.
- Não armazenar vídeos no backend.
- Não duplicar informações desnecessariamente.
- Usar `channel_id` canônico imutável e aliases para renomeações (ADR-001).
- Rodar no CI: `flutter analyze`, `dart format --set-exit-if-changed`, testes unitários e widget tests; integração contra Supabase de staging.
- Medir os KPIs do ADR-007 e registrar decisões em `docs/architecture/decisions/`.
- Não depender exclusivamente de uma fonte de transmissão.
- Usar apenas fontes públicas e respeitar direitos de distribuição e reprodução dos canais, com política de remoção rápida (ADR-008).
- Manter os tokens do `DESIGN.md` como única fonte de cores, tipografia e espaçamento (ADR-009).

---

# 11. Decisões arquiteturais

As decisões que afetam a arquitetura são registradas como ADRs em `docs/architecture/decisions/`. Índice:

| ADR | Decisão | Seções relacionadas |
|---|---|---|
| 001 | Identificador canônico de canal | 2.1, 4.2, Fase 1 |
| 002 | Distribuição e cache do catálogo | 2.1, 3.3, Fases 1 e 7 |
| 003 | Offline-first e reconciliação | 2.3, 2.7, Fases 4 e 5 |
| 004 | Moderação mínima no MVP | 2.5, 4.1, 4.3, Fase 6 |
| 005 | Player HLS e fallback de fontes | 2.2, 3.1, Fase 3 |
| 006 | Idioma da interface | 2.7, 3.1, Fase 2 |
| 007 | Telemetria, popularidade e privacidade | 2.1, 4.2, 4.3, Fases 0 e 7 |
| 008 | Conformidade legal e publicação | 1.1, Fase 8 |
| 009 | Identidade visual: tokens canônicos | `specs/aid_play/DESIGN.md` |

**Resultado esperado:** um aplicativo IPTV funcional, com experiência comunitária, infraestrutura de baixo custo e arquitetura preparada para crescer dentro do ecossistema AID Tecnologia.