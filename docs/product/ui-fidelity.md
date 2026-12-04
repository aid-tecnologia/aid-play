# Checklist de fidelidade visual

Todas as telas do AID Play devem ser conferidas contra o protótipo correspondente em `specs/` **antes** de serem consideradas concluídas. Este documento é a fonte de verdade do processo; ele complementa as matrizes de validação do `implementation-plan.md`.

> **Nota (04/12/2026):** os status "✅ fiel" abaixo significam fidelidade **estrutural e funcional**, não paridade visual. A auditoria em `docs/product/pixel-perfect-audit.md` concluiu que **0 de 18 entradas são pixel-perfect** (13 estruturalmente fiéis, 3 parciais e 2 fiéis com ressalvas). Nesta rodada o tema centralizou CTA/segmentos/inputs e a versão passou a vir do pacote; as capturas das 17 telas foram atualizadas no aparelho (média do diff: 90,4%).
>
> **Divergências deliberadas (ADR-011):** prévia de vídeo no hero da Home, filtro de categoria/país **no lugar** (sem empilhar telas), busca da AppBar **só na Home**, rolagem infinita no Explorar e **tela única** de canal (Detalhes + Player). Esses ajustes são decisões de UX documentadas — quando a captura divergir da spec nesses pontos, não é regressão.

## Regras obrigatórias

1. **Tokens, nunca hex isolado:** usar `AppColors`/`AppTheme`; paleta canônica definida em ADR-009.
2. **Textos em ARB:** toda string visível ao usuário fica em `app/lib/l10n/app_pt.arb` (73 chaves, ADR-006). Tokens de marca (ex.: "4K UHD") podem ser literais.
3. **Componentes compartilhados:** reutilizar `ChannelCard`, `ChannelTile`, `LiveBadge`, `SectionHeader`, `LoadingState`, `EmptyState`, `ErrorState`.
4. **Estados:** carregando, vazio e erro sempre implementados.
5. **Adaptação:** conferir o protótipo em largura de celular; tablets/desktop seguem o `DESIGN.md`.
6. **Evidência:** anexar captura do dispositivo ao relatório da atividade quando a tela for marcada como concluída.

> Correção aplicada no passe de 29/11/2026: `ColorScheme.fromSeed` estava sem `brightness: Brightness.dark`, deixando `surfaceContainer*` claro e quebrando a fidelidade do dark mode. Há teste de regressão em `app/test/core/theme/app_theme_test.dart`.
7. **Dependência de fase:** elementos que exigem dados de fases posteriores (avaliações, histórico, favoritos, player) podem ficar como placeholder **explícito**, mas a estrutura visual deve corresponder ao protótipo.

> Passo de fidelidade de 30/11/2026 (commits `f58b6b7` a `4ceb95d`): onboarding com colagem por slide, dots clicáveis e CTA "Começar"; "Assistidos recentemente" na home; hero/filtros/ordenação na lista de canais; notas em `ChannelCard`/`ChannelTile` via `allRatingSummariesProvider` (uma consulta, sem N+1); contadores e comentário próprios no perfil; identidade + "% recomendam" + "Útil" em avaliações; OTP de 6 dígitos e ações secundárias corrigidas; modal com sentimento, tags e diagnósticos; player com glassmorphism, título e cards ricos de "Próximos".

## Mapa de telas

| Spec | Tela no app | Fase | Situação | Observações |
|---|---|---|---|---|
| `aid_play_splash_screen` | `SplashScreen` | 2 | ✅ fiel | Gradiente, logo, selo PRO, chips, progresso, versão |
| `aid_play_onboarding` | `OnboardingScreen` | 2 | ✅ fiel | 3 páginas com colagem própria, dots clicáveis, CTA "Começar", botão gradiente, link Sign In |
| `aid_play_home` | `HomeScreen` | 2 | ✅ fiel | Header, destaques (prévia de vídeo muda do card centralizado, ADR-011), chips de categoria/país (todas as facetas, com nome legível, ADR-011), populares, top rated, "Assistidos recentemente" (F4) e notas (F5) |
| `aid_play_explore` | `ExploreScreen` | 2 | ✅ fiel | Mic, labels, filtros **completos** de categoria/país/idioma com "Todos" e nome legível (ADR-011), ordenação, notas nos cards e rolagem infinita. Busca só no campo (AppBar só na Home). Cards usam logos (catálogo não tem thumbnails) |
| `aid_play_category_details` | `ChannelListScreen` | 2 | ✅/⚠️ | Hero com pill de contagem, três linhas de filtro (categoria/país/idioma) que refiltram no lugar, sem corte de facetas e com nomes legíveis (ADR-011), ordenação paginada, grade 2 colunas e coração no card. Falta segmento de qualidade (sem dado no catálogo) |
| `aid_play_channel_details` | `PlayerScreen` (tela única) | 2 | ✅/⚠️ | Tela única (ADR-011): autoplay ao abrir, player inline com fallback/fullscreen, identidade, chips, lista, avaliações com histograma, fontes, comentários e similares. Falta descrição (inexistente no catálogo) |
| `aid_play_sign_in` | `SignInScreen` | 5 | ✅/⚠️ | Login real validado no aparelho, nó de streaming, cloud sync, TV Code e convidado; OAuth Google/Apple permanece placeholder |
| `aid_play_sign_up_register` | `SignUpScreen` | 5 | ✅ | Cadastro real com perfil criado por trigger, checklist de senha, alertas e links legais |
| `aid_play_forgot_password` | `ForgotPasswordScreen` | 5 | ✅ | Fluxo de recuperação com Supabase Auth, formas alternativas e suporte |
| `aid_play_email_verification` | `EmailVerificationScreen` | 5 | ✅/⚠️ | OTP de 6 dígitos validado, reenvio com contador e ações secundárias corrigidas. OAuth permanece placeholder |
| `aid_play_live_player` | `PlayerScreen` (rota `/player` redireciona) | 3 | ✅/⚠️ | Player agora vive na tela única de canal (ADR-011), com autoplay, LIVE pulsante, ícone HD, glassmorphism σ12, fullscreen e fontes com fallback. Falta EPG real |
| `aid_play_rate_review_modal` | `RateReviewModal` | 5 | ✅ fiel | 1–5 estrelas com glow, sentimento, tags de qualidade, diagnósticos, meta do canal, footer de diretrizes e scrim borrado |
| `aid_play_ratings_reviews` | `RatingsReviewsScreen` | 5 | ✅ fiel | Identidade do canal, média, distribuição, "% recomendam", pills de aspectos, "Útil", sort (incluindo menor nota) e feed com leitura pública |
| `aid_play_history` | `HistoryScreen` | 4 | ✅/⚠️ | Continuar assistindo, grupos por data, filtros, limpar, sheet de opções (favorito/EPG/remover) e CTA "Explore Live TV" |
| `aid_play_profile` | `ProfileScreen` | 4/5 | ✅/⚠️ | Avatar com câmera, verificado, "Sync Active", share, contadores reais e seções Audio/Legendas, Assinatura, Notificações e Legal |
| `aid_play_settings` | `SettingsScreen` | 4 | ✅ | Preferências locais persistentes, reconciliação manual e todas as seções do spec (perfil/VIP, buffer, User-Agent, áudio/legendas, EPG, legal) |

### Spec adicional criada na Fase 6

| Spec | Tela | Situação |
|---|---|---|
| `aid_play_create_list` | `CreateListSheet` + `ListsScreen` | ✅ protótipo em `specs/aid_play_create_list/code.html`, com scrim borrado, validado no aparelho |

## Checklist por tela (copiar para a validação da atividade)

- [ ] Header/AppBar com os mesmos elementos do protótipo (logo, título, ações, avatar)
- [ ] Ordem e hierarquia das seções idênticas ao protótipo
- [ ] Cores, tipografia, raios e espaçamento conferidos com `DESIGN.md`
- [ ] Badges/pílulas (LIVE, HD/4K) na mesma posição e com os mesmos tokens
- [ ] Cards com a mesma proporção e informações (quando os dados existirem)
- [ ] Estados de carregamento, vazio e erro
- [ ] Textos em ARB, sem literals fora dos tokens de marca
- [ ] Captura no dispositivo anexada
