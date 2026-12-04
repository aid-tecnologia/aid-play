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
- **A própria referência está corrompida em um caso:** `specs/aid_play_category_details/screen.png` mostrava a tela de onboarding ("PILLAR 01 • WORLD IPTV", "Discover Global Channels", "Continue", "Skip"), não o `code.html` da categoria. **Corrigido em 03/12/2026:** a prévia foi re-renderizada do `code.html` com Chrome headless na geometria original (390×884 @2x).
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
| 1 | `aid_play_splash_screen` | `SplashScreen` | E | Logo do projeto; 4 glows, 4 estados e loader determinístico implementados (`5f02087`); ondas/grid do protótipo ainda ausentes |
| 2 | `aid_play_onboarding` | `OnboardingScreen` | E | Slides 2–3 alinhados a Performance/Comunidade e 5 estrelas (`64d50f5`); colagens externas continuam ausentes |
| 3 | `aid_play_home` | `HomeScreen` | E | Assistidos recentemente agora com capa, LIVE e nota (`adc0587`); cards usam logo em vez de thumbnail e não há pills HD/4K (sem dado no catálogo) |
| 4 | `aid_play_explore` | `ExploreScreen` | E | Grid, busca, sort e empty state funcionais; cards usam logo e não há pills HD/4K |
| 5 | `aid_play_category_details` | `ChannelListScreen` | **P** | Grade 2 colunas com capas (`25b0710`), coração de favorito no card e pill de contagem com ponto pulsante (03/12); faltam imagem/descrição no hero, segmento 4K/HD, audiência e card de jogos (sem dado no catálogo) |
| 6 | `aid_play_channel_details` | `ChannelDetailsScreen` | **P** | Hero centralizado com share flutuante, logo 96 transbordante, favorito ao lado de Watch Live, composer inline com estrelas e similares w-40 (03/12); sem foto/`verified`/descrição (sem dado no catálogo) |
| 7 | `aid_play_live_player` | `PlayerScreen` | E | Vídeo arredondado com margens, ponto pulsante, ícone HD, estrelas inline e blur σ12 (03/12); sem programa/EPG e thumbs → logos (sem dado no catálogo) |
| 8 | `aid_play_rate_review_modal` | `RateReviewModal` | E | Scrim borrado, meta line derivada do catálogo, footer de diretrizes, glow no submit/estrelas e pílula de arraste (03/12); sem `verified`/FHD e texto pré-preenchido (sem dado/demo no protótipo) |
| 9 | `aid_play_sign_in` | `SignInScreen` | E | TV Code, cloud sync, convidado e nó de streaming adicionados (`3a1e9aa`); faltam pills/estado "Connected" e SVGs Google/Apple |
| 10 | `aid_play_sign_up_register` | `SignUpScreen` | E | Chip 1080p, checklist de senha, alertas, links legais e badge de criptografia adicionados (`2758736`); campo Public ID segue sem backend |
| 11 | `aid_play_forgot_password` | `ForgotPasswordScreen` | E | Formas alternativas (magic link/SMS/Android TV), dica de spam e suporte adicionados (`887d60e`) |
| 12 | `aid_play_email_verification` | `EmailVerificationScreen` | E | Contador de 30 s no reenvio (`1d1f833`); OTP sem glow e textos ainda traduzidos |
| 13 | `aid_play_history` | `HistoryScreen` | ✅/⚠️ | Sheet de opções (favorito/EPG/remover) e CTA "Explore Live TV" adicionados (`d4f9fdd`); cards seguem com logo em vez de thumbnail (decisão aceita) |
| 14 | `aid_play_profile` | `ProfileScreen` | E | Verificado, foto, share, "Sync Active" e seções de áudio/assinatura/notificações/legal adicionados (`c5025da`); card de review segue simplificado |
| 15 | `aid_play_settings` | `SettingsScreen` | ✅/⚠️ | Todas as seções do spec presentes (`bdbfd27`, `d4f9fdd`): perfil/VIP, buffer, User-Agent, áudio/legendas, ambiente do player, densidade EPG e legal. Diferenças residem em dimensões/widgets M3 |
| 16 | `aid_play_ratings_reviews` | `RatingsReviewsScreen` | E | Pills de aspectos (qualidade/áudio/conteúdo) adicionadas (03/12); "Most Helpful", "Verified Viewer" e contagem de "Útil" seguem sem dado no backend |
| 17 | `aid_play_create_list` | `CreateListSheet` | E | Scrim borrado (σ12 + lowest/70) implementado via rota própria com pílula de arraste do spec (03/12); dimensões e widgets M3 diferentes |
| 18 | `specs/aid_play/DESIGN.md` | sistema visual | **P** | Inter, escala tipográfica, superfícies e chips pill implementados; faltam glassmorphism, mini-player e grid responsivo generalizado |

**Contagem final (18 entradas):** **0 pixel-perfect · 13 estruturalmente fiéis · 3 parciais · 2 fiéis com ressalvas.**

## Auditoria de 03/12/2026 — as 17 telas (spec × captura × código)

**Escopo:** as 17 specs de `specs/aid_play_*/` versus as capturas de `docs/product/screenshots/` e o código em `app/lib/`. O player tem seção própria logo abaixo; esta rodada cobre as 16 restantes com o mesmo método (ler `code.html`, comparar `screen.png` × captura, confirmar no código com `file:line`).

**Procedência das capturas:** todas as 16 vinham do commit `0d23aa9` (03/12 00:47), **anteriores** a mudanças de UI já commitadas — `f108a9c` (02:04, hero de `channel_details` e modal de avaliação), `f55a270` (10:57, pill de contagem e coração em `category_details`) e `223f330` (18:22, chips da home em linha única com scroll). Onde isso ocorre, a divergência é de **evidência**, não de código, e está marcada abaixo. A captura do `splash_screen` estava **inteiramente preta** (média 0,35/255) e foi substituída por uma captura real do aparelho; o score saiu de 86,9%/21,6% 🔴 para **90,9%/74,6% 🟢**.

| # | Spec | Score (sim./tol.) | Veredito | Principal divergência (evidência) |
|---|---|---|---|---|
| 1 | `splash_screen` | 90,9% / 74,6% 🟢 | E | Fundo com gradiente roxo/glows nos cantos em vez de `#111318` + grid radial; emblema PNG 108 sem auras/ondas; "AID Play" sem gradiente; tagline `bodyLarge`; badges sem separadores; loader ~347dp e ciclo de 350ms (`splash_screen.dart:56-66, 74-110, 112-162, 168-225`) |
| 2 | `onboarding` | 90,0% / 78,5% 🟢 | E | Pill do topo teal em vez de `surface-container-high`; hero 210/raio 20 vs `aspect-4/3`/raio 12; mock cards sem subtítulo/bandeira/rotação; título 20 vs 24; CTA 54/raio 16 vs 48/raio 12 (`onboarding_screen.dart:62-85, 124-135, 171-198, 300-336`) |
| 3 | `home` | 89,2% / 76,6% 🟢 | E | `SectionHeader` com padding 4 e chevron em toda ação; destaque 280×240 vs `w-[85%]`; populares em grade 2 col vs rail; top-rated 280 vs 176; sem barra de progresso em "Assistidos". **Chips em 2 linhas é captura antiga** — o código já usa 1 linha com scroll (`home_screen.dart:91-114, 175-228`; `section_header.dart:21-51`) |
| 4 | `explore` | 87,6% / 71,9% 🟢 | E | Header sem busca/avatar; busca `OutlineInputBorder` raio 4 vs `surface-container-low` h-12 raio 12; labels acima vs inline; país/idioma como códigos crus (`us`, `eng`); contagem 16px quebrando em 2 linhas; `DropdownButton` vs pill; empty state sem "Reset Filters" (`explore_screen.dart:60-83, 109-162, 167-173, 247-287`) |
| 5 | `category_details` | 86,9% / 68,7% 🟡 | **P** | Header sem voltar; hero sem foto/descrição; 12 chips de categoria+país vs só países + segmento de qualidade; cards sem 4K/programa/audiência/"Watch"; rodapé de jogos ausente. **Pill de contagem e coração já existem no código** (captura antiga) (`channel_list_screen.dart:94, 133-188, 208-279, 305-314`) |
| 6 | `channel_details` | 66,3% / 49,6% 🟡 | **P** | **Captura anterior a `f108a9c`** (hero antigo). No código: hero full-bleed vs card com margem; sem `verified`/subtítulo; "Assistir" em estádio + botão extra "Adicionar à lista"; avaliações em `tertiary`/barras 5px; reviews sem estrelas; similares sem "Ver tudo"; seção "Fontes" extra (`channel_details_screen.dart:80-225, 301-415, 423-491`) |
| 7 | `live_player` | 87,3% / 70,9% 🟢 | E | Ver seção detalhada abaixo |
| 8 | `rate_review_modal` | 90,0% / 81,8% 🟢 | E | Sheet cobre a tela toda vs começar a ~25%; `surfaceContainerLow` vs `surfaceContainer`; header copy/estilo; "Limpar" `OutlinedButton` vs "Cancel" preenchido; "Enviar" em `primary` lavanda vs `primaryContainer`; rodapé abaixo da dobra. **Pílula de arraste já existe no código** (captura antiga) (`rate_review_modal.dart:166-207, 416-495`) |
| 9 | `sign_in` | 92,9% / 86,4% 🟢 | E | Emblema 84/halo 120 vs 64 glass; card de sync sem dot; campos M3 outline vs preenchidos; "Pular" sem fundo; CTA 52/raio 14 vs 48/raio 12; social placeholders; card de convidado flat (`sign_in_screen.dart:128-338`; `auth_widgets.dart:24-74, 160-171`) |
| 10 | `sign_up_register` | 89,7% / 80,0% 🟢 | E | Card de abertura flat vs mesh/eyebrow com ícone; chips em `Wrap` de 3 linhas vs linha com scroll; floating labels vs label acima; força sem painel/dot; checklist sem pills; `Switch` roxo vs teal; social placeholders; selo sem fundo (`sign_up_screen.dart:171-272, 274-317, 357-447`) |
| 11 | `forgot_password` | 92,1% / 86,5% 🟢 | E | Título 20 vs 28; subtítulo fala em link vs código de 6 dígitos; campo outline vs preenchido; card de dica ganha título; hero quadrado vs círculos + ponto verde; alternativas sem chevron/"Fast"/QR; rodapé abaixo da dobra (`forgot_password_screen.dart:104-205`; `auth_widgets.dart:38-47, 81-139`) |
| 12 | `email_verification` | 92,5% / 85,5% 🟢 | E | Pill "Verificar e-mail" vs "Step 2 of 2"; subtítulo link vs código; card de reenvio `AuthStatusCard` truncado; "Reenviar Reenviar" duplicado; selo de escudo flutuando solto (`Positioned(right: 78)`); slots 46×56 sem glow; bento `OutlinedButton`; promo genérica (`email_verification_screen.dart:177-360`; `auth_widgets.dart:49-65`) |
| 13 | `history` | 89,3% / 79,8% 🟢 | ✅/⚠️ | `ListTile` transparente vs card com thumb 112×80 e badges; seção **"Continuar assistindo" extra** com barra fixa em 65% (`history_screen.dart:208-218, 331-390`); cor de grupo fixa; "Limpar" outlined; sheet sem título/blur (`:34-59, 292-324`) |
| 14 | `profile` | 90,8% / 83,8% 🟢 | E | Card `surfaceContainer`/raio 16 vs `low`/raio 12; avatar 72 vs 80; identidade e-mail vs "@handle • Member since"; botões outlined vs preenchidos; stats sem cores; atividade da comunidade em fallback; grupos em `ListTile` isolados; "Sair" outlined (`profile_screen.dart:52-90, 184-204, 244-382`) |
| 15 | `settings` | 89,8% / 77,5% 🟢 | ✅/⚠️ | Header sem voltar/avatar; banner sem nome/VIP/plano; títulos de seção sem ícone/badge; `SegmentedButton` seleciona em **teal** e "Automático" cortado; switches sem subtítulo; User-Agent em campo vs pill; Interface antes de Áudio; conta/sobre com chevrons (`settings_screen.dart:160-195, 217-255, 304-440, 447-543`) |
| 16 | `ratings_reviews` | 85,8% / 70,8% 🟢 | E | Header sem voltar; identidade sem bandeira/LIVE/categoria; CTA em `primary` lavanda vs `primaryContainer`; **pills de aspectos já existem no código** (captura antiga); sort sem "Most Helpful"; estado vazio no lugar do feed; bento raio 20 vs 12; barra rápida plana (`ratings_reviews_screen.dart:73-77, 155-186, 257-431, 624-669`) |
| 17 | `create_list` | 93,9% / 89,2% 🟢 | E* | **Captura inválida:** mostra o sheet "Adicionar à lista" sobre *Detalhes do canal* (com spinner), não o `CreateListSheet` (`add_to_list_sheet.dart:75, 91`). No código: sheet raio 28 vs 24; header sem ícone/fundo; contador "0/60"; `SegmentedButton` teal; CTA `primary` claro; card de lista M3 (`create_list_sheet.dart:95-198`; `lists_screen.dart:168-230`) |

\* `create_list` mantém o veredito de código, mas **não tem evidência visual válida** nesta rodada.

**Achados transversais (valem para várias telas):**

1. **Botão de ação com token trocado.** A spec usa `primary-container` (violeta `#7657F6`) em CTAs; o app usa `FilledButton` padrão = `primary` (lavanda `#CABEFF`) em `rate_review_modal.dart:443`, `ratings_reviews_screen.dart:155` e `create_list_sheet.dart:181`. É o ajuste de maior impacto por linha de código.
2. **`SegmentedButton` sem override de cor.** Seleção sai em `secondaryContainer` (teal) onde a spec pede violeta — `settings_screen.dart:525-543` e `create_list_sheet.dart:158-179`.
3. **`InputDecoration` M3 outline** em todas as telas de formulário (sign in/up, forgot, OTP, busca do explore) onde a spec tem caixa preenchida sem borda. Corrigir no tema resolve 5 telas de uma vez.
4. **Capturas defasadas** em `home`, `category_details`, `channel_details`, `rate_review_modal`, `ratings_reviews` e `create_list`. Antes de qualquer nova rodada de pixel-perfect, é preciso recapturar — hoje o diff mede código antigo (ou, no caso do `create_list`, outro fluxo).
5. **Versão fixa no texto.** O splash e Configurações mostram `v1.0.0` porque `versionLabel` é string literal em `app_pt.arb:247` e `app_pt_BR.arb:247`, sem ligação com `pubspec.yaml` (build atual `1.0.1+2`).

**Ações priorizadas (menor esforço → maior impacto):**

1. Recapturar as 6 telas com evidência defasada/inválida e regerar `diff-report.md`.
2. Ligar `versionLabel` à versão real do pacote (`package_info_plus` ou constante gerada).
3. Centralizar no tema: CTA `primaryContainer`, `SegmentedButton` violeta, input preenchido — resolve divergências em ~8 telas.
4. Só então atacar gaps estruturais por tela (`category_details`/`channel_details` continuam **P** por seções e dados ausentes).

**Veredito:** nenhum veredito muda nesta rodada — **0 PF · 13 E · 3 P · 2 ✅/⚠️**. O que muda é a qualidade da evidência: o 🔴 do splash era captura preta, e 6 telas estão sendo medidas contra versões antigas do app.

## Auditoria de 03/12/2026 — player ao vivo em dispositivo real

**Escopo:** `aid_play_live_player` (`PlayerScreen`) versus `specs/aid_play_live_player/{code.html,screen.png}`.
**Método:** captura no dispositivo real (Xiaomi 2303ERA42L, 1080×2400, APK release `1.0.1-dev` do flavor `dev`, canal Telecine Premium reproduzindo), comparação visual seção a seção e leitura do código em `app/lib/features/player/presentation/player_screen.dart`. `scripts/diff_screens.py`: **87,3% de similaridade / 70,9% dos pixels na tolerância (🟢)** — +0,6 p.p. em relação à captura anterior do emulador (86,7%/70,8%). A captura versionada em `docs/product/screenshots/aid_play_live_player.png` foi atualizada com a evidência do aparelho.

**O que confere com a spec:** card de vídeo com margem e raio 12 (`player_screen.dart:360-364`); pílula LIVE do vídeo em `error/90` com ponto pulsante (`:437-457`); quality pill `HD 1080p • Fonte N` (`:458-482`); play/pause central e fullscreen (`:419-432`, `:515-534`); card de canal com `surfaceContainer` raio 16; bloco de nota com estrela `tertiary` e estrelas inline da média (`:650-688`); "Baixa latência" com ponto `secondary` (`:700-715`); gradiente/scrims de legibilidade; tipografia Inter e fundo `#111318` canônicos.

**Divergências residuais (por seção):**

| Seção | Spec | App | Causa |
|---|---|---|---|
| Header | voltar + logo h-8 + "Live Player" + foto | logo + título + avatar de ícone, sem voltar | `AppBar` padrão com `leading: AppBarLogo` (`:263-274`); foto de perfil depende de dado do usuário |
| Vídeo (estado) | controles sempre visíveis | controles auto-ocultam após 4 s reproduzindo (`:110-118`) | decisão de player de TV — a captura pega o vídeo em reprodução; tocar revela pílulas/play/fullscreen |
| Card do canal | logo 48 rounded-xl; favorito circular `w-10`; bloco de nota em `surface-container-low`; bandeira 🇬🇧 | logo círculo 40; `IconButton` sem fundo; bloco em `surface-container-high` (`:653`); sem bandeira | widgets/dimensões M3; bandeira não faz parte do modelo exibido |
| Selo LIVE no card | não existe (só no vídeo, em `error`) | `LiveBadge` verde (`secondary`) ao lado do nome (`:636`) | design system compartilhado de listas (`live_badge.dart`), não o token `error` do vídeo |
| Stream Sources | título `title-md` 16; chips `rounded-xl` com ícone e nomenclatura "Source N - Primary/Backup HD/SD" | título `titleLarge` 18 (`:704`); `ChoiceChip` pill "Fonte N • HLS" (`:724-736`) | chip global pill (`a26945f`); catálogo não expõe qualidade por fonte, só o formato |
| Up Next | "Quick Switch"; thumb 80×48 com badge LIVE sobreposto; pill de nota (★ 4.7) à direita | sem "Quick Switch"; logo 56×40; `Card`+`ListTile`; badge ao lado do nome; play como ação; nota no subtítulo quando existe | sem thumbnails (limitação aceita); componentes M3 |

**Veredito:** o player mantém **E — estruturalmente fiel** (`pixel-perfect-audit.md`), sem regressões nesta rodada. O caminho para PF continua o mesmo: componentes base da spec (header com blur, chips rounded-xl, pill de nota nos cards) e dados que o catálogo não tem (EPG/qualidade/foto).

## Atualização de 30/11/2026 — logo do projeto

O usuário forneceu `specs/logo.jpeg` (1024×1024, marca "aid" em quatro quadrantes). A partir dele foram gerados:

- `app/assets/images/logo.png` — RGBA com fundo transparente (67 KB), usado pelo app via `AppLogo`/`AppBarLogo` (`app/lib/shared/widgets/app_logo.dart`, com fallback para ícone caso o asset falte). Registrado em `app/pubspec.yaml`.
- `specs/logo.svg` — versão vetorial (5 paths, ~4 KB), traçada a partir da quantização em 6 cores e contornos; é uma aproximação do JPEG, não um desenho vetorial original.

A marca substituiu ícones genéricos em 13 telas: splash, home, Sign In, Sign Up, Forgot Password, Explore, Categoria, Detalhes do canal, Player, Histórico, Perfil, Configurações e Avaliações.

Isso resolve o item "logo ausente" levantado na auditoria, mas **não altera os vereditos**: o app usa PNG (o Flutter não renderiza SVG nativamente) e permanecem os bloqueadores de tipografia, superfícies e thumbnails.

## Atualização de 03/12/2026 — divergências restantes de fidelidade

Rodada de fechamento das divergências apontadas na última revisão visual (análise limpa, 95 testes passando):

- **`aid_play_rate_review_modal`** — banner do canal com linha secundária derivada do catálogo (`extension CatalogChannelMeta`, ex.: "UK • general"); footer "Diretrizes da Comunidade" com shield; glow roxo no botão de envio e nas estrelas selecionadas (`StarRow.glow`); pílula de arraste do spec; abertura sobre scrim escurecido e borrado.
- **`aid_play_category_details`** — prévia da spec re-renderizada do `code.html` (a referência corrompida mostrava onboarding); no app, coração de favorito direto na grade (mesmo repositório dos detalhes) e pill de contagem com ponto pulsante no hero.
- **`aid_play_channel_details`** — hero reestruturado: banner 208 com gradiente, share flutuante (`ios_share`), logo 96×96 transbordando o banner, identidade centralizada e favorito (48×48) ao lado de Watch Live; composer inline com estrelas na seção de comentários (pill "Escrever avaliação" + nota + comentário publicados juntos); rail de similares com a largura do spec (w-40).
- **`aid_play_ratings_reviews`** — pills de aspectos do stream (Qualidade de transmissão / Sincronização de áudio / Conteúdo e notícias), informativas.
- **`aid_play_create_list`** — scrim `surface-container-lowest/70 + backdrop-blur-md` via `showBlurredBottomSheet` (rota própria com fade + slide; `showModalBottomSheet` não permite personalizar o scrim). Em API 28 o `BackdropFilter` já borrava a tela inteira na nav (`9b3a50a`); aqui o efeito fica confinado à rota do sheet.

Continuam sem dado no catálogo/backend (limitação aceita): foto do hero, `verified` de canal, FHD/1080p real, descrição, "Most Helpful", "Verified Viewer" e contagem de "Útil".

## Atualização de 02/12/2026 — seções e componentes

Rodada de fechamento das divergências estruturais (todos os commits com `flutter analyze` limpo e 94 testes passando):

| Commit | Mudança |
|---|---|
| `8431e68` | Inter embarcada, `textTheme` do DESIGN.md e `surfaceContainer*` canônicos |
| `5f02087` | Splash com auras, estados progressivos, loader determinístico e cards radius 12 |
| `64d50f5` | Slides 2–3 do onboarding alinhados às specs |
| `9b3a50a` / `f03fc04` | Nav inferior translúcida; `BackdropFilter` removido por borrar a tela em API 28 |
| `bdbfd27` / `d4f9fdd` | Configurações completas (perfil/VIP, buffer, User-Agent, áudio/legendas, EPG, legal) e opções do histórico |
| `25b0710` | Lista de categoria em grade 2 colunas com capas |
| `2758736` | Cadastro com checklist de senha, chips, alertas e links legais |
| `3a1e9aa` | Login com nó de streaming, cloud sync, TV Code e convidado |
| `5086555` | Histograma de notas no card de avaliações do canal |
| `f253166` | Ordenação por menor nota nas avaliações |
| `adc0587` | Assistidos recentemente com capa, LIVE e nota |
| `c5025da` | Perfil com verificado, sync ativo, share e seções do spec |
| `887d60e` / `1d1f833` | Recuperação de senha (formas alternativas/suporte) e contador de reenvio |
| `a26945f` | Tema global de chips em formato pill |

## O que está de fato validado

- Paleta primária canônica e `Brightness.dark` com teste de regressão (`app/test/core/theme/app_theme_test.dart`).
- Hierarquia, fluxos e estados: busca, filtros, ordenação, auth, player, favoritos, histórico, avaliações, listas — 94 testes Dart passando e `flutter analyze` limpo no commit auditado.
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
- ⏳ **4. Componentes base** — quase concluído. Já feitos: radius 12 nos cards (`5f02087`), splash com auras/estados/loader (`5f02087`), slides 2–3 do onboarding (`64d50f5`), nav inferior translúcida **sem blur** (`9b3a50a`, `f03fc04` — o `BackdropFilter` borrava a tela inteira em API 28), tema global de chips pill (`a26945f`), configurações completas (`bdbfd27`, `d4f9fdd`), telas de auth (`3a1e9aa`, `2758736`, `887d60e`, `1d1f833`) e `SegmentedButton` compacto sem ícone de seleção (rótulos como "Automática"/"Equilibrado" quebravam em 3 linhas). Resta decidir sobre AppBar translúcida: sem blur e sobre fundo da mesma cor o ganho é imperceptível.
- ✅ **5. Capturas** — as 17 telas do app foram capturadas no emulador (1080×2400) em `docs/product/screenshots/`. O emulador usa GPU software e o Impeller falhava com `EGL Error 12288`; o `AndroidManifest.xml` de **debug** desliga o Impeller (`io.flutter.embedding.android.EnableImpeller=false`) apenas para AVDs — builds de release seguem com Impeller.
- ✅ **6. Golden tests + script de diff** (03/12/2026) — goldens das telas estáveis (splash, onboarding, home, settings) em `app/test/goldens/`, na superfície das capturas (1080×2400 @2.625). **macOS-only**: goldens dependem da renderização da plataforma, então o CI (Linux) os pula. O harness dos widget tests foi extraído para `test/helpers/pump_app.dart`. `scripts/diff_screens.py` compara cada captura com a prévia da spec e gera `docs/product/screenshots/diff-report.md` — média de similaridade 88,3%, com `splash_screen` 🔴 (glows divergentes: só 21,6% dos pixels na tolerância) e a referência corrompida de `category_details` sinalizada. O script também pegou um overflow real de 2,8px na splash em larguras estreitas (corrigido).
- ⏳ **7. Reclassificação** — evidência medida registrada no `diff-report.md`; os vereditos da tabela seguem estruturais porque a paridade visual não foi atingida (nenhuma tela PF).

### Capturas versionadas (`docs/product/screenshots/`)

`splash_screen`, `onboarding`, `home`, `explore`, `category_details`, `channel_details`, `live_player`, `rate_review_modal`, `ratings_reviews`, `create_list`, `sign_in`, `sign_up_register`, `forgot_password`, `email_verification`, `history`, `profile`, `settings` — 17 PNGs, 1080×2400, emulador `sdk_gphone64_arm64` (API 36) com o flavor `dev`.

Observações: as capturas de `profile`/`history` foram feitas com uma conta real; `settings` e as telas de auth foram refeitas após o ajuste do `SegmentedButton`. O cadastro de teste `qashot1203@example.com` foi criado no Supabase de dev para chegar em `email_verification`.

Validação após os itens 1–2: `flutter analyze` limpo e **94 testes Dart passando**.

## Limitações desta auditoria

- Não houve execução do app em dispositivo nem captura nova durante esta auditoria; as conclusões vêm de código, specs e medição de tema.
- O worktree tem alterações locais não relacionadas a esta auditoria (player fallback, catálogo, plugins), que não foram tocadas; os números de testes/analyze se referem ao estado com essas alterações presentes.
- "Pixel-perfect" pressupõe mesma largura, densidade, fonte e dados; mesmo com os itens acima, telas alimentadas por dados dinâmicos (ratings, histórico, catálogo) só podem ser comparadas com fixtures fixos.
