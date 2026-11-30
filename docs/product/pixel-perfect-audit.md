# Auditoria de pixel-perfect

**Data:** 30/11/2026
**Escopo:** 17 specs em `specs/aid_play_*/code.html` + `specs/aid_play/DESIGN.md` versus o código em `app/lib/` no commit `6c3a733`.
**Método:** comparação spec ↔ código com evidência por linha; medição dos tokens resolvidos em runtime (teste探针 temporário, removido); inventário de imagens versionadas.

## Resposta curta

**Não. Nenhuma tela é pixel-perfect.**

O que existe é **fidelidade estrutural e funcional**: quase todas as seções, fluxos e estados dos protótipos estão implementados e testados. A fidelidade **visual**, no sentido estrito de reproduzir o `screen.png` pixel a pixel, não foi atingida — e não pode ser comprovada, porque **não existe nenhuma captura do app versionada no repositório**.

As três razões de maior peso, com evidência:

1. **Tipografia diferente da spec.** `AppTheme.dark` declara `fontFamily: 'Inter'` (`app/lib/core/theme/app_theme.dart:9`) mas o projeto não embute a fonte (`app/pubspec.yaml:91-108` — bloco `fonts:` comentado) nem define `textTheme` (`app_theme.dart:44-58`). Em runtime os estilos são os defaults Material 3.
2. **Tokens de superfície gerados, não canônicos.** `ColorScheme.fromSeed(...).copyWith(...)` (`app_theme.dart:12-42`) sobrescreve apenas uma parte da paleta; `surfaceContainer*` continua vindo do gerador e diverge do `DESIGN.md`.
3. **Assets das specs indisponíveis.** As specs usam dezenas de fotos/thumbnails em URLs do Googleusercontent e SVGs inline; o catálogo do app expõe apenas `logo` (`app/lib/features/catalog/domain/catalog_models.dart:32`).

## Achados globais

### 1. Escala tipográfica — spec ≠ runtime

Medido em `Theme.of(context).textTheme` com `AppTheme.dark`:

| Style usado no app | Runtime (medido) | Token equivalente no spec | Spec |
|---|---|---|---|
| `displayLarge` | 57 px / 400 / ls −0.25 | `display-lg-mobile` | 28 px / 700 / ls −0.02em |
| `headlineMedium` | 28 px / 400 / ls 0 | `headline-md` | 20 px / 600 / ls −0.01em |
| `titleLarge` | 22 px / 400 / ls 0 | `title-lg` | 18 px / 600 / ls −0.005em |
| `titleMedium` | 16 px / 400 / ls 0.15 | `title-md` | 16 px / 600 / ls 0 |
| `bodyLarge` | 16 px / 400 / ls 0.5 | `body-lg` | 16 px / 400 / ls 0 |
| `bodyMedium` | 14 px / 400 / ls 0.25 | `body-md` | 14 px / 400 / ls 0 |

Fonte: `specs/aid_play/DESIGN.md:52-108` e medição via teste temporário (`Theme.of(context).textTheme`). Além da geometria, `fontFamily: 'Inter'` sem arquivo `.ttf`/`.otf` no bundle significa fallback para a fonte do sistema no aparelho (confirmado: não há fontes Inter em `app/build/**/flutter_assets/fonts/` — só `MaterialIcons` e `CupertinoIcons`).

### 2. Tokens de cor: primários OK, superfícies divergentes

Os tokens canônicos `primary`, `secondary`, `tertiary`, `surface`, `onSurface`, `outline` etc. foram replicados corretamente (`app/lib/core/theme/app_colors.dart:10-44`) e há teste de regressão (`app/test/core/theme/app_theme_test.dart`). Já os tons de superfície usados em cards, pills, sheets e scrims vêm do gerador:

| Token | `DESIGN.md` | Runtime |
|---|---|---|
| `surface-container-lowest` | `#0C0E13` | `#0F0D13` |
| `surface-container-low` | `#1A1B21` | `#1C1B20` |
| `surface-container` | `#1E1F25` | `#201F24` |
| `surface-container-high` | `#282A2F` | `#2B292F` |
| `surface-container-highest` | `#33353A` | `#36343A` |

A diferença é pequena isoladamente, mas aparece em praticamente todo componente e invalida qualquer comparação pixel a pixel.

### 3. Ausência de evidência visual

- `git ls-files` com extensões de imagem retorna apenas os 17 `specs/<tela>/screen.png` (prévias dos próprios HTML, conforme `README.md:48`) e os 5 ícones launcher do Android.
- **A própria referência está corrompida em um caso:** `specs/aid_play_category_details/screen.png` mostra a tela de onboarding ("PILLAR 01 • WORLD IPTV", "Discover Global Channels", "Continue", "Skip"), não o `code.html` da categoria.
- `docs/product/ui-fidelity.md:12` exige captura do dispositivo ao marcar uma tela como concluída; `docs/product/player-validation.md:12,33,47` afirma "capturas anexadas", e `implementation-plan.md:429` cita validação "por capturas de tela" — nenhum arquivo está anexado.
- Não há golden tests/screenshot tests (`app/test/` contém apenas testes funcionais/widget).
- Consequência: os status "✅ fiel" do checklist atual são **afirmações de estrutura**, não de paridade visual.

### 4. Assets externos que o app não consegue reproduzir

| Spec | Uso | App |
|---|---|---|
| `home` | 11 thumbnails cinematográficos (estúdios, estádios), logo e foto de perfil | `ChannelCard` usa `Image.network(logo, fit: contain)` sobre `surfaceContainerHigh` |
| `explore` | 6 thumbnails (Globo, ESPN, Euronews, CNN, Arte, Crunchyroll) | mesmo acima |
| `onboarding` | 3 fotos de fundo + mocks inclinados, flags, estrelas | gradiente + ícones; conteúdo dos slides 2–3 semanticamente diferente (performance/comunidade → favoritos/opinião) |
| `history`, `profile`, `settings`, `ratings_reviews`, `sign_in` | logos, avatares, retratos, preview de legenda | ícones/iniciais ou nada |
| `splash` | logo SVG inline com ondas de broadcast | `Icons.play_arrow_rounded` |

`docs/product/ui-fidelity.md` já registrava a limitação de thumbnails, mas isso impede pixel-paridade — não é um detalhe cosmético.

### 5. Widgets Material 3 versus HTML customizado

AppBar opaco (spec: `bg-surface/80 + backdrop-blur-xl`), `FilterChip`/`DropdownButton`/`SegmentedButton`/`SwitchListTile`/`LinearProgressIndicator` padrões, radius 16 em vez de 12, `Wrap` em vez de scroller horizontal, `SnackBar` em vez de pill, `NavigationBar` em vez da nav h-20 com blur. São divergências sistemáticas, não pontuais.

## Veredito por tela

Legenda: **P** = parcial (seções/elementos faltando) · **E** = estruturalmente fiel (hierarquia bate, visual não) · **PF** = pixel-perfect.

| # | Spec | Tela | Veredito | Principal divergência |
|---|---|---|---|---|
| 1 | `aid_play_splash_screen` | `SplashScreen` | E | Logo SVG com ondas → ícone; 4 glows/grid ausentes; 4 estados de status → texto fixo; loader indeterminado |
| 2 | `aid_play_onboarding` | `OnboardingScreen` | **P** | 3 colagens externas ausentes; slides 2–3 com conteúdo diferente; sem mocks/flags/estrelas |
| 3 | `aid_play_home` | `HomeScreen` | E | 11 thumbnails → logos; sem pills HD/4K; "Assistidos recentemente" sem capa/LIVE/progresso/nota |
| 4 | `aid_play_explore` | `ExploreScreen` | E | 6 thumbnails → logos; busca/sort/empty state com estilos e comportamentos diferentes; sem HD/4K |
| 5 | `aid_play_category_details` | `ChannelListScreen` | **P** | Grid 2 colunas → lista 1 coluna; sem imagem/descrição no hero, segmento 4K/HD, badges, audiência, coração, "Watch" e card de jogos; `screen.png` da pasta está trocado (mostra onboarding) |
| 6 | `aid_play_channel_details` | `ChannelDetailsScreen` | **P** | Hero sem foto, sem `verified`/descrição, título ~36 px vs 24 px; histograma 5★ e composer inline ausentes; similares 280 px vs 160 px |
| 7 | `aid_play_live_player` | `PlayerScreen` | E | Estrutura/overlays preservados; sem poster/rounded, ponto pulsante, ícone HD, estrelas inline e programa/EPG; blur σ8 vs 12; thumbs → logos |
| 8 | `aid_play_rate_review_modal` | `RateReviewModal` | E | Blocos preservados; faltam backdrop blur, `verified`/FHD, texto e contador pré-preenchidos, checks iniciais nas tags, footer e glow; título traduzido |
| 9 | `aid_play_sign_in` | `SignInScreen` | **P** | Botão TV Code/QR ausente; logo; pills; labels flutuantes; SVGs Google/Apple; estado "Connected" |
| 10 | `aid_play_sign_up_register` | `SignUpScreen` | **P** | Sem chip 1080p, checklist de senha, card de notificações, links Termos/Privacidade e badge de criptografia |
| 11 | `aid_play_forgot_password` | `ForgotPasswordScreen` | **P** | "Connect via Android TV" e "Contact Support" ausentes; copy e estados divergentes |
| 12 | `aid_play_email_verification` | `EmailVerificationScreen` | E | Contador regressivo do reenvio ausente; OTP sem glow; textos fixos do spec substituídos |
| 13 | `aid_play_history` | `HistoryScreen` | ✅/⚠️ | Sheet de opções (favorito/EPG/remover) e CTA "Explore Live TV" adicionados (`d4f9fdd`); cards seguem com logo em vez de thumbnail (decisão aceita) |
| 14 | `aid_play_profile` | `ProfileScreen` | **P** | Badge verificado, foto, share, "Sync Active"; card de review; Audio/Subtitles, Assinatura, Notificações e Legal ausentes |
| 15 | `aid_play_settings` | `SettingsScreen` | ✅/⚠️ | Todas as seções do spec presentes (`bdbfd27`, `d4f9fdd`): perfil/VIP, buffer, User-Agent, áudio/legendas, ambiente do player, densidade EPG e legal. Diferenças residem em dimensões/widgets M3 |
| 16 | `aid_play_ratings_reviews` | `RatingsReviewsScreen` | E | Números dinâmicos no lugar dos fixos; faltam pills de qualidade, 5 chips de sort, "Verified Viewer"/"24 Helpful" |
| 17 | `aid_play_create_list` | `CreateListSheet` | E | Sheet completo e funcional; dimensões, blur do scrim e widgets M3 diferentes |
| 18 | `specs/aid_play/DESIGN.md` | sistema visual | **P** | Tokens primários corretos; Inter não embarcada, escala tipográfica e superfícies divergentes; sem glassmorphism/mini-player/grid responsivo generalizado |

**Contagem final (18 entradas):** **0 pixel-perfect · 8 estruturalmente fiéis · 10 parciais.**

## Atualização de 30/11/2026 — logo do projeto

O usuário forneceu `specs/logo.jpeg` (1024×1024, marca "aid" em quatro quadrantes). A partir dele foram gerados:

- `app/assets/images/logo.png` — RGBA com fundo transparente (67 KB), usado pelo app via `AppLogo`/`AppBarLogo` (`app/lib/shared/widgets/app_logo.dart`, com fallback para ícone caso o asset falte). Registrado em `app/pubspec.yaml`.
- `specs/logo.svg` — versão vetorial (5 paths, ~4 KB), traçada a partir da quantização em 6 cores e contornos; é uma aproximação do JPEG, não um desenho vetorial original.

A marca substituiu ícones genéricos em 13 telas: splash, home, Sign In, Sign Up, Forgot Password, Explore, Categoria, Detalhes do canal, Player, Histórico, Perfil, Configurações e Avaliações.

Isso resolve o item "logo ausente" levantado na auditoria, mas **não altera os vereditos**: o app usa PNG (o Flutter não renderiza SVG nativamente) e permanecem os bloqueadores de tipografia, superfícies e thumbnails.

## O que está de fato validado

- Paleta primária canônica e `Brightness.dark` com teste de regressão (`app/test/core/theme/app_theme_test.dart`).
- Hierarquia, fluxos e estados: busca, filtros, ordenação, auth, player, favoritos, histórico, avaliações, listas — 83 testes Dart passando e `flutter analyze` limpo no commit auditado.
- Correções de fidelidade estrutural de 30/11/2026 (commits `f58b6b7`..`6c3a733`) fecharam as seções e elementos ausentes identificados na auditoria anterior.
- Nada disso equivale a pixel-paridade: testes funcionais não comparam geometria, cor resolvida ou imagem.

## Plano para atingir pixel-perfect

1. **Embarcar Inter** (arquivos `.ttf` + bloco `fonts:` no `pubspec.yaml`) e definir `textTheme` explícito com os 8 estilos do `DESIGN.md` (tamanho, peso, line-height, letter-spacing).
2. **Sobrescrever `surfaceContainer*`** com `AppColors` via `copyWith`, e adicionar esses tokens ao teste de tema.
3. **Produzir thumbnails/assets** no catálogo (ou usar as URLs das specs) para substituir `fit: contain` do logo por capas 16:9; decidir o que fazer quando não houver dado (placeholder explícito).
4. **Ajustar os componentes base** do tema (AppBar translúcida com blur, chips, radius 12, nav h-20, scrims).
5. **Capturar as 18 telas no mesmo dispositivo** das specs e anexar em `docs/product/screenshots/`; atualizar `ui-fidelity.md` com evidência.
6. **Adicionar golden tests** para as telas estáveis (splash, onboarding, home, configurações) e um script de diff automatizado spec↔captura.
7. Só então reclassificar o checklist: "✅ fiel" deve significar paridade visual medida, não presença de widget.

## Progresso do plano

- ✅ **1. Inter + escala tipográfica** — fonte variável embarcada em `app/assets/fonts/`, `textTheme` explícito com os 15 estilos do `DESIGN.md` (commit `8431e68`).
- ✅ **2. Tokens de superfície** — `surfaceContainer*` fixados com `AppColors` e cobertos por testes de regressão (commit `8431e68`).
- ✅ **3. Assets/thumbnails — decisão: manter como está.** O catálogo expõe apenas `logo` (`catalog_models.dart:32`, `parse.py:180`) e `ChannelCard` usa esse logo sobre fundo escuro. Não haverá campo `thumbnail` nem URLs das specs; a diferença em relação às fotos dos protótipos passa a ser **limitação Aceita**, não pendência.
- ⏳ **4. Componentes base** — AppBar translúcida com blur e chips/pills ainda pendentes. Já feitos: radius 12 nos cards (`5f02087`), splash com auras/estados progressivos/loader determinístico (`5f02087`), slides 2–3 do onboarding alinhados às specs (`64d50f5`), nav inferior translúcida com blur (`9b3a50a`), configurações completas (`bdbfd27`, `d4f9fdd`) e opções do histórico (`d4f9fdd`).
- ⏳ **5–7. Capturas, golden tests e reclassificação** — capturas começaram no dispositivo; falta o conjunto completo das 18 telas.

Validação após os itens 1–2: `flutter analyze` limpo e **94 testes Dart passando**.

## Limitações desta auditoria

- Não houve execução do app em dispositivo nem captura nova durante esta auditoria; as conclusões vêm de código, specs e medição de tema.
- O worktree tem alterações locais não relacionadas a esta auditoria (player fallback, catálogo, plugins), que não foram tocadas; os números de testes/analyze se referem ao estado com essas alterações presentes.
- "Pixel-perfect" pressupõe mesma largura, densidade, fonte e dados; mesmo com os itens acima, telas alimentadas por dados dinâmicos (ratings, histórico, catálogo) só podem ser comparadas com fixtures fixos.
