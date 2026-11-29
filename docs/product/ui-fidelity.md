# Checklist de fidelidade visual

Todas as telas do AID Play devem ser conferidas contra o protótipo correspondente em `specs/` **antes** de serem consideradas concluídas. Este documento é a fonte de verdade do processo; ele complementa as matrizes de validação do `implementation-plan.md`.

## Regras obrigatórias

1. **Tokens, nunca hex isolado:** usar `AppColors`/`AppTheme`; paleta canônica definida em ADR-009.
2. **Textos em ARB:** toda string visível ao usuário fica em `app/lib/l10n/app_pt.arb` (73 chaves, ADR-006). Tokens de marca (ex.: "4K UHD") podem ser literais.
3. **Componentes compartilhados:** reutilizar `ChannelCard`, `ChannelTile`, `LiveBadge`, `SectionHeader`, `LoadingState`, `EmptyState`, `ErrorState`.
4. **Estados:** carregando, vazio e erro sempre implementados.
5. **Adaptação:** conferir o protótipo em largura de celular; tablets/desktop seguem o `DESIGN.md`.
6. **Evidência:** anexar captura do dispositivo ao relatório da atividade quando a tela for marcada como concluída.

> Correção aplicada no passe de 29/11/2026: `ColorScheme.fromSeed` estava sem `brightness: Brightness.dark`, deixando `surfaceContainer*` claro e quebrando a fidelidade do dark mode. Há teste de regressão em `app/test/core/theme/app_theme_test.dart`.
7. **Dependência de fase:** elementos que exigem dados de fases posteriores (avaliações, histórico, favoritos, player) podem ficar como placeholder **explícito**, mas a estrutura visual deve corresponder ao protótipo.

## Mapa de telas

| Spec | Tela no app | Fase | Situação | Observações |
|---|---|---|---|---|
| `aid_play_splash_screen` | `SplashScreen` | 2 | ✅ fiel | Gradiente, logo, selo PRO, chips, progresso, versão |
| `aid_play_onboarding` | `OnboardingScreen` | 2 | ✅ fiel | 3 páginas, colagem, eyebrow, botão gradiente, link Sign In |
| `aid_play_home` | `HomeScreen` | 2 | ✅/⚠️ | Passe de fidelidade aplicado: header com logo+avatar, destaques, chips de categoria e país com bandeiras, populares. Faltam notas (F5) e "Continuar assistindo" (F4) |
| `aid_play_explore` | `ExploreScreen` | 2 | ✅/⚠️ | Passe de fidelidade aplicado: mic, labels, filtros, ordenação "Mais populares"/"A-Z". Cards usam logos (catálogo não tem thumbnails) |
| `aid_play_category_details` | `ChannelListScreen` | 2 | ⚠️ parcial | Lista filtrada com paginação; sem arte de destaque |
| `aid_play_channel_details` | `ChannelDetailsScreen` | 2 | ✅/⚠️ | Passe de fidelidade aplicado: hero em gradiente, compartilhar, favorito visual, avaliações em breve, streams. Faltam descrição (inexistente no catálogo), avaliações reais (F5) e similares |
| `aid_play_sign_in` | `SignInScreen` | 5 | ✅/⚠️ | Login real validado no aparelho; OAuth Google/Apple permanece placeholder |
| `aid_play_sign_up_register` | `SignUpScreen` | 5 | ✅ | Cadastro real com perfil criado por trigger |
| `aid_play_forgot_password` | `ForgotPasswordScreen` | 5 | ✅ | Fluxo de recuperação com Supabase Auth |
| `aid_play_email_verification` | `EmailVerificationScreen` | 5 | ✅/⚠️ | Reenvio de e-mail; verificação conferida no perfil |
| `aid_play_live_player` | `PlayerScreen` | 3 | ✅/⚠️ | Overlay de controles, LIVE, fonte/qualidade, fullscreen, fontes, avaliação em breve. Glassmorphism do spec ainda simplificado |
| `aid_play_rate_review_modal` | `RateReviewModal` | 5 | ✅ | Modal 1–5 estrelas + comentário; escrita real validada no aparelho |
| `aid_play_ratings_reviews` | `RatingsReviewsScreen` | 5 | ✅ | Média, distribuição e feed com leitura pública de notas |
| `aid_play_history` | `HistoryScreen` | 4 | ✅/⚠️ | Continuar assistindo, grupos por data, filtros, limpar, card de sincronização. Faltam dados de nuvem (F5) |
| `aid_play_profile` | `ProfileScreen` | 4/5 | ✅/⚠️ | Avatar, contadores reais, seções e atalhos. Avaliações e conta entram na F5 |
| `aid_play_settings` | `SettingsScreen` | 4 | ✅/⚠️ | Preferências locais persistentes e reconciliação manual. Conta/assinatura entram na F5 |

### Spec adicional criada na Fase 6

| Spec | Tela | Situação |
|---|---|---|
| `aid_play_create_list` | `CreateListSheet` + `ListsScreen` | ✅ protótipo em `specs/aid_play_create_list/code.html`, validado no aparelho |

## Checklist por tela (copiar para a validação da atividade)

- [ ] Header/AppBar com os mesmos elementos do protótipo (logo, título, ações, avatar)
- [ ] Ordem e hierarquia das seções idênticas ao protótipo
- [ ] Cores, tipografia, raios e espaçamento conferidos com `DESIGN.md`
- [ ] Badges/pílulas (LIVE, HD/4K) na mesma posição e com os mesmos tokens
- [ ] Cards com a mesma proporção e informações (quando os dados existirem)
- [ ] Estados de carregamento, vazio e erro
- [ ] Textos em ARB, sem literals fora dos tokens de marca
- [ ] Captura no dispositivo anexada
