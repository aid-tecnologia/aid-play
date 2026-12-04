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

## Auditoria de 04/12/2026 — as 17 telas (spec × captura × código)

**Escopo:** as 17 specs de `specs/aid_play_*/` versus as capturas de `docs/product/screenshots/` e o código em `app/lib/`. O player tem seção própria logo abaixo; esta rodada cobre as 16 restantes com o mesmo método (ler `code.html`, comparar `screen.png` × captura, confirmar no código com `file:line`).

**O que mudou nesta rodada:**

- **Tema centralizado (ADR-009).** `AppTheme` passou a definir `filledButtonTheme` (CTA em `primaryContainer` `#7657F6`, raio 12, altura mínima 48), `segmentedButtonTheme` (seleção violeta, não teal) e `inputDecorationTheme` (caixa preenchida `surface-container-low`, raio 12, sem contorno, foco violeta). Os `OutlineInputBorder` locais foram removidos de sign in/up, forgot, explore, catálogo, relatório e comentários.
- **Versão real.** `versionLabel` e `aboutSubtitle` agora usam `package_info_plus` via `AppVersion`; splash, Configurações e Perfil mostram **v1.0.1-dev (2)** em vez de literais `v1.0.0`/`v2.4.0`.
- **Capturas atualizadas no aparelho** (Xiaomi 2303ERA42L, 1080×2400, APK release `1.0.1-dev`, versionCode 2): splash, home, explore, category_details, channel_details, rate_review_modal, ratings_reviews, create_list, sign_in, sign_up_register, forgot_password, settings e profile. As capturas antigas de `home`, `category_details`, `channel_details`, `rate_review_modal`, `ratings_reviews` e `create_list` mediam versões anteriores do app (a de `create_list` mostrava outro fluxo); isso está resolvido.
- **Header canônico.** Novo `AidAppBar` (`app/lib/shared/widgets/aid_app_bar.dart`) centraliza voltar, logo, título, busca e avatar na ordem e presença de cada spec; aplicado em home, explore, perfil, histórico, categoria, canal, avaliações, player, configurações e listas. O `AppBarLogo` — que punha a logo no lugar do voltar — foi removido.
- **`SectionHeader` alinhado.** Padding 16 igual ao dos cards, ação em `bodySmall`/`primary`, chevron opcional (`showActionIcon`) e dot "no ar" estático. Na Home, "No ar agora" deixou de ser link e "History"/"Ver todos" mantêm o chevron como na spec.
- **Segunda leva de capturas** após o header: home, explore, category_details, channel_details, ratings_reviews, live_player, profile, settings e history.

| # | Spec | Score (sim./tol.) | Veredito | Principal divergência (evidência) |
|---|---|---|---|---|
| 1 | `splash_screen` | 90,9% / 74,6% 🟢 | E | Fundo com gradiente roxo/glows nos cantos em vez de `#111318` + grid radial; emblema PNG 108 sem auras/ondas; "AID Play" sem gradiente; tagline `bodyLarge`; badges sem separadores; loader ~347dp e ciclo de 350ms (`splash_screen.dart:56-66, 74-110, 112-162, 168-225`) |
| 2 | `onboarding` | 90,0% / 78,5% 🟢 | E | Pill do topo teal em vez de `surface-container-high`; hero 210/raio 20 vs `aspect-4/3`/raio 12; mock cards sem subtítulo/bandeira/rotação; título 20 vs 24; CTA 54/raio 16 vs 48/raio 12 (`onboarding_screen.dart:62-85, 124-135, 171-198, 300-336`) |
| 3 | `home` | 88,7% / 75,5% 🟢 | E | Destaque 280×240 vs `w-[85%]`; populares em grade 2 col vs rail; top-rated 280 vs 176; sem barra de progresso em "Assistidos" (`home_screen.dart:91-114, 175-228`). Headers e chips já alinhados à spec |
| 4 | `explore` | 87,9% / 71,7% 🟢 | E | Labels de filtro acima vs inline; país/idioma como códigos crus (`us`, `eng`); contagem 16px quebrando em 2 linhas; `DropdownButton` vs pill; empty state sem "Reset Filters"; `childAspectRatio: 0.95` (`explore_screen.dart:60-83, 109-162, 167-185, 247-287`). Busca já preenchida |
| 5 | `category_details` | 87,3% / 67,9% 🟡 | **P** | Hero sem foto/descrição; 12 chips de categoria+país vs só países + segmento de qualidade; cards sem 4K/programa/audiência/"Watch"; rodapé de jogos ausente (`channel_list_screen.dart:94, 133-188, 208-279, 305-314`). Pill de contagem e coração já visíveis |
| 6 | `channel_details` | 89,4% / 74,9% 🟢 | **P** | Hero full-bleed vs card com margem; sem `verified`/subtítulo; botão extra "Adicionar à lista" fora da spec; avaliações em `tertiary`/barras 5px; reviews sem estrelas; similares sem "Ver tudo"; seção "Fontes" extra (`channel_details_screen.dart:80-225, 301-415, 423-491`). CTA já em violeta/raio 12 |
| 7 | `live_player` | 87,7% / 75,3% 🟢 | E | Ver seção detalhada abaixo |
| 8 | `rate_review_modal` | 91,0% / 82,6% 🟢 | E | Sheet cobre a tela toda vs começar a ~25%; `surfaceContainerLow` vs `surfaceContainer`; header copy/estilo; "Limpar" `OutlinedButton` vs "Cancel" preenchido; rodapé abaixo da dobra (`rate_review_modal.dart:166-207, 416-495`). Pílula de arraste e CTA violeta já visíveis |
| 9 | `sign_in` | 92,2% / 85,6% 🟢 | E | Emblema 84/halo 120 vs 64 glass; card de sync sem dot; "Pular" sem fundo; CTA 52/raio 14 vs 48/raio 12; social placeholders; card de convidado flat (`sign_in_screen.dart:128-338`; `auth_widgets.dart:24-74, 160-171`). Inputs já preenchidos |
| 10 | `sign_up_register` | 91,4% / 83,7% 🟢 | E | Card de abertura flat vs mesh/eyebrow com ícone; chips em `Wrap` de 3 linhas vs linha com scroll; força sem painel/dot; checklist sem pills; `Switch` roxo vs teal; social placeholders; selo sem fundo (`sign_up_screen.dart:171-272, 274-317, 357-447`). Inputs já preenchidos |
| 11 | `forgot_password` | 93,5% / 88,8% 🟢 | E | Título 20 vs 28; subtítulo fala em link vs código de 6 dígitos; card de dica ganha título; hero quadrado vs círculos + ponto verde; alternativas sem chevron/"Fast"/QR; rodapé abaixo da dobra (`forgot_password_screen.dart:104-205`; `auth_widgets.dart:38-47, 81-139`). Input já preenchido |
| 12 | `email_verification` | 92,5% / 85,5% 🟢 | E | Pill "Verificar e-mail" vs "Step 2 of 2"; subtítulo link vs código; card de reenvio `AuthStatusCard` truncado; "Reenviar Reenviar" duplicado; selo de escudo flutuando solto (`Positioned(right: 78)`); slots 46×56 sem glow; bento `OutlinedButton`; promo genérica (`email_verification_screen.dart:177-360`; `auth_widgets.dart:49-65`) |
| 13 | `history` | 88,1% / 77,3% 🟢 | ✅/⚠️ | `ListTile` transparente vs card com thumb 112×80 e badges; seção **"Continuar assistindo" extra** com barra fixa em 65% (`history_screen.dart:208-218, 331-390`); cor de grupo fixa; "Limpar" outlined; sheet sem título/blur (`:34-59, 292-324`) |
| 14 | `profile` | 91,3% / 84,5% 🟢 | E | Card `surfaceContainer`/raio 16 vs `low`/raio 12; avatar 72 vs 80; identidade e-mail vs "@handle • Member since"; botões outlined vs preenchidos; stats sem cores; atividade da comunidade em fallback; grupos em `ListTile` isolados; "Sair" outlined (`profile_screen.dart:52-90, 184-204, 244-382`). Header, versão e avatar já fiéis |
| 15 | `settings` | 90,8% / 78,8% 🟢 | ✅/⚠️ | Banner sem nome/VIP/plano; títulos de seção sem ícone/badge; switches sem subtítulo; User-Agent em campo vs pill; Interface antes de Áudio; conta/sobre com chevrons (`settings_screen.dart:160-195, 217-255, 304-440, 447-543`). Segmentos já em violeta e versão dinâmica |
| 16 | `ratings_reviews` | 87,3% / 67,9% 🟡 | E | Identidade sem bandeira/LIVE/categoria; sort sem "Most Helpful"; estado vazio no lugar do feed; bento raio 20 vs 12; barra rápida plana (`ratings_reviews_screen.dart:73-77, 155-186, 257-431, 624-669`). CTA violeta e pills de aspectos já visíveis |
| 17 | `create_list` | 96,2% / 91,8% 🟢 | E | Sheet raio 28 vs 24; header sem ícone/fundo; contador "0/60"; card de lista M3 (`create_list_sheet.dart:95-198`; `lists_screen.dart:168-230`). CTA e segmentos já em violeta; captura agora mostra o fluxo correto |

**Impacto no diff automático:** média **88,5% → 90,4%**. Ganhos por tela: `channel_details` 66,3% → **89,5%** (captura antiga), `create_list` 93,9% → **96,2%** (agora com o sheet correto), `forgot_password` 92,1% → **93,5%**, `sign_up` 89,7% → **91,4%**, `rate_review_modal` 90,0% → **91,0%**, `settings` 89,8% → **90,8%**, `ratings_reviews` 85,8% → **87,4%**, `profile` 90,8% → **91,3%**, `splash` 86,9%/21,6% 🔴 → **90,9%/74,6% 🟢** (captura preta substituída).

**Achados transversais corrigidos nesta rodada:**

1. ~~CTA em `primary` lavanda~~ → `primaryContainer` violeta e raio 12 no tema (afetava rate modal, ratings, create list, sign in/up, forgot).
2. ~~`SegmentedButton` selecionando em teal~~ → seleção violeta no tema (settings, create list).
3. ~~Inputs M3 com contorno~~ → caixa preenchida `surface-container-low` e raio 12 (5 telas de formulário + busca).
4. ~~Versão fixa `v1.0.0`/`v2.4.0`~~ → `package_info_plus` no splash, Configurações e Perfil.
5. ~~Header sem voltar/logo/avatar conforme a tela~~ → `AidAppBar` único aplicado em 11 telas, com os itens que cada spec mostra.
6. ~~`SectionHeader` desalinhado e com chevron em tudo~~ → padding 16, ação `bodySmall` e chevron opcional.

**O que resta (por esforço):**

1. **Cards M3:** `Card`/`ListTile` vs cards da spec (raio 12/16, thumbs 16:9, pills de qualidade) — depende de thumbnails, EPG, `verified` e descrição, que o catálogo não expõe.
2. **Seções editoriais:** hero de categoria, "Top 10 esta semana", rodapé de jogos e feed de avaliações dependem de dados que o manifesto não traz.
3. **Telas ainda não recapturadas nesta build:** `onboarding` e `email_verification` (não afetadas pelo header) — atualizar na próxima rodada para manter todas as evidências na mesma build.

**Veredito:** nenhum veredito muda — **0 PF · 13 E · 3 P · 2 ✅/⚠️**. A rodada fechou as divergências de CTA, segmentos, inputs, versão, header e `SectionHeader`; o que resta é estrutural (cards/seções) e depende de dados do catálogo.

## Rodada de ajustes de UX (ADR-011, 04/12/2026)

Mudanças **deliberadas** fora dos protótipos — não são regressões de fidelidade:

- **Home:** o hero "No ar agora" reproduz a prévia **muda** do card centralizado (um stream por vez, liberado ao rolar ou sair da Home; falha cai para a logo).
- **Categoria/País:** as pills refiltram a mesma lista, com opção "Todos"; o filtro da rota continua como ponto de partida (deep-link).
- **Explorar:** "Todos" volta a limpar os filtros (bug de `copyWith` com nulos), a busca da AppBar fica só na Home e a lista carrega por rolagem infinita.
- **Canal único:** `/channel/:id` passou a concentrar player (autoplay) + detalhes; `/player/:id` redireciona. O histórico é gravado ao abrir a tela (quando há fonte).
- **Filtros completos e com nome:** as facetas deixam de ser cortadas em 5/6 itens e passam a exibir nomes ("English", "🇺🇸 United States", "General"), baixados dos catálogos de referência. A lista de categoria/país ganha as três linhas de filtro (incluindo idioma) do Explorar.

As capturas e a média de diff dessas telas serão atualizadas na próxima rodada no aparelho.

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
