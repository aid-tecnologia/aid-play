# Diff spec ↔ captura

Gerado por `scripts/diff_screens.py` (tolerância ≤ 24/255).

| Spec | Similaridade | Pixels na tolerância | Nota |
|---|---|---|---|
| `aid_play_category_details` | 88.2% | 80.3% | 🔴 referência inválida spec mostra a tela de onboarding, não a categoria |
| `aid_play_channel_details` | 66.3% | 49.6% | 🟡 |
| `aid_play_create_list` | 93.9% | 89.2% | 🟢 |
| `aid_play_email_verification` | 92.5% | 85.5% | 🟢 |
| `aid_play_explore` | 87.6% | 71.9% | 🟢 |
| `aid_play_forgot_password` | 92.1% | 86.5% | 🟢 |
| `aid_play_history` | 89.3% | 79.8% | 🟢 |
| `aid_play_home` | 89.2% | 76.6% | 🟢 |
| `aid_play_live_player` | 86.7% | 70.8% | 🟢 |
| `aid_play_onboarding` | 90.0% | 78.5% | 🟢 |
| `aid_play_profile` | 90.8% | 83.8% | 🟢 |
| `aid_play_rate_review_modal` | 90.0% | 81.8% | 🟢 |
| `aid_play_ratings_reviews` | 85.8% | 70.8% | 🟢 |
| `aid_play_settings` | 89.8% | 77.5% | 🟢 |
| `aid_play_sign_in` | 92.9% | 86.4% | 🟢 |
| `aid_play_sign_up_register` | 89.7% | 80.0% | 🟢 |
| `aid_play_splash_screen` | 86.9% | 21.6% | 🔴 |

**Média de similaridade:** 88.3%

Score alto não equivale a pixel-perfect: dados dinâmicos (catálogo,
notas, histórico) e assets ausentes pesam no diff. Use o número para
comparar evolução entre rodadas, não como veredito absoluto.
