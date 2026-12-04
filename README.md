# AID Play

Aplicativo de **televisão ao vivo pela internet (IPTV)** da **AID Tecnologia**. O produto permite descobrir canais por país, idioma e categoria, assistir a transmissões HLS, favoritar canais, avaliar emissoras e compartilhar comentários.

> **Status:** **Fases 0 a 7 validadas**. App com autenticação, sincronização, comunidade, rankings, listas, moderação, cache offline e monitoramento diário de streams. Próxima etapa: Fase 8 (publicação na Play Store).

## Visão geral

- **Catálogo** alimentado pelo [IPTV-org](https://github.com/iptv-org/iptv), publicado como JSON versionado e independente dos dados comunitários.
- **Descoberta por categoria, país e idioma**, com as três facetas completas e nomes legíveis ("English", "United States", "General"), filtrando a própria lista sem empilhar telas.
- **Player HLS** com autoplay, tela cheia com proporção preservada, fontes alternativas e fallback automático. A tela do canal reúne player e detalhes. O aplicativo não hospeda nem retransmite vídeos.
- **Uso livre sem cadastro** para assistir, favoritar e consultar histórico localmente.
- **Conta opcional** (Supabase Auth) para sincronizar favoritos/histórico, avaliar, comentar e criar listas.
- **Comunidade moderada** com denúncias, regra automática de ocultação e revisão administrativa.

### Stack

| Camada | Tecnologia |
|---|---|
| Aplicativo | Flutter + Dart |
| Estado / navegação | Riverpod / GoRouter |
| Player | `video_player` (ExoPlayer/AVPlayer) atrás de `VideoPlayerPort`, com fork local do `video_player_android` para fallback de decodificador (ADR-005) |
| Persistência local | SQLite (catálogo) + SharedPreferences (favoritos, histórico, ajustes) |
| Backend | Supabase (Postgres, Auth, RLS, Edge Functions) |
| Catálogo | IPTV-org → GitHub Actions → `manifest.json` + chunks gzip |
| Telemetria | Firebase Crashlytics + Analytics |
| Qualidade | `flutter analyze`, `dart format`, `flutter test`, goldens e `scripts/diff_screens.py` |
| CI | GitHub Actions: analyze, format, test e build APK dev |

## Documentação

| Documento | Conteúdo |
|---|---|
| [Plano de implementação](implementation-plan.md) | Escopo, arquitetura, banco de dados, telas, 9 fases com matrizes de atividades/validação/entregável e critérios do MVP |
| [Design system](specs/aid_play/DESIGN.md) | Cores, tipografia, espaçamento, componentes e adaptação responsiva |
| [Decisões arquiteturais](docs/architecture/decisions/README.md) | ADRs 001–011 (IDs de canal, catálogo, sincronização, moderação, player, i18n, telemetria, conformidade, identidade visual, curadoria de streams e ajustes de UX) |
| [Schema do catálogo](docs/database/catalog-schema.md) | Fontes do IPTV-org, regras de importação e artefatos gerados |
| [Importador](catalog/importer/README.md) | Como gerar/atualizar o catálogo localmente |
| [Curadoria do catálogo](catalog/curation/README.md) | Remoção e adição manual de streams (emissoras locais) e caminho de PR no IPTV-org |
| [Checklist de fidelidade visual](docs/product/ui-fidelity.md) | Mapa das 17 specs e validação obrigatória de cada tela |
| [Auditoria de pixel-perfect](docs/product/pixel-perfect-audit.md) | Comparação spec ↔ app por tela, com métricas e pendências estruturais |
| [Validação do player](docs/product/player-validation.md) | Critérios ADR-005, streams reais testados e pendências |
| [Schema do Supabase](docs/database/supabase-schema.md) | Tabelas, RLS e como aplicar a migration |
| [Monitoramento de streams](docs/product/stream-health.md) | Job diário de saúde das fontes e relatórios |
| [Telemetria](docs/product/telemetry-events.md) | Eventos enviados e auditoria de PII |
| [Segurança](docs/product/security-check.md) | RLS, chaves e varredura de segredos |
| [Matriz de dispositivos](docs/product/device-matrix.md) | API levels testados e limitações |
| [Relatório E2E](docs/product/e2e-report.md) | Fluxos testados, bugs encontrados/corrigidos e pendências |
| [Ambientes e comandos](docs/product/environment.md) | Flavors `dev`/`prod`, `dart-define` e builds APK/AAB |
| [Firebase](docs/product/firebase-setup.md) | Crashlytics/Analytics, `google-services.json` e configuração |

## Protótipos de tela

Cada pasta contém `code.html` (protótipo navegável em Tailwind CSS) e `screen.png` (prévia). Abra o `code.html` no navegador — ele usa CDN do Tailwind e Google Fonts, portanto requer internet.

**Primeiros passos**
- [Splash screen](specs/aid_play_splash_screen/code.html)
- [Onboarding](specs/aid_play_onboarding/code.html)
- [Entrar](specs/aid_play_sign_in/code.html)
- [Cadastro](specs/aid_play_sign_up_register/code.html)
- [Esqueci a senha](specs/aid_play_forgot_password/code.html)
- [Verificação de e-mail](specs/aid_play_email_verification/code.html)

**Descoberta**
- [Início](specs/aid_play_home/code.html)
- [Explorar / buscar](specs/aid_play_explore/code.html)
- [Detalhes da categoria](specs/aid_play_category_details/code.html)
- [Detalhes do canal](specs/aid_play_channel_details/code.html)

**Reprodução e comunidade**
- [Player ao vivo](specs/aid_play_live_player/code.html)
- [Avaliar e comentar](specs/aid_play_rate_review_modal/code.html)
- [Avaliações e comentários](specs/aid_play_ratings_reviews/code.html)
- [Histórico](specs/aid_play_history/code.html)
- [Criar lista](specs/aid_play_create_list/code.html)

**Conta**
- [Perfil](specs/aid_play_profile/code.html)
- [Configurações](specs/aid_play_settings/code.html)

## Estrutura do repositório

```text
aid-play/
├── README.md
├── implementation-plan.md
├── app/                      # Flutter: lib/, test/, android/, plugins/, assets/
├── catalog/                  # importador, curadoria e artefatos gerados (chunks gzip)
├── docs/
│   ├── architecture/decisions/   # ADRs 001–011
│   ├── database/                 # schemas do catálogo e do Supabase
│   └── product/                  # fidelidade, player, ambientes, segurança, E2E...
├── scripts/                  # diff_screens.py (spec ↔ captura)
├── specs/                    # 17 protótipos navegáveis + DESIGN.md
├── supabase/                 # migrations, config e functions
└── .github/workflows/        # CI, geração do catálogo e saúde dos streams
```

O código do aplicativo segue `lib/core` (tema, router, armazenamento), `lib/features/<feature>` (domain/data/application/presentation) e `lib/shared` (widgets e utilitários). O detalhamento das camadas está na seção 9 do [plano de implementação](implementation-plan.md).

## Executando o aplicativo

Consulte [ambientes e comandos](docs/product/environment.md) para executar os flavors `dev`/`prod` e compilar APK/AAB. As credenciais do Supabase são passadas por `--dart-define-from-file` a partir de `app/env.dev.json` (modelo em `app/env.example.json`, ignorado pelo Git).

A telemetria usa **Firebase Crashlytics + Analytics**, já ativada com `app/android/app/google-services.json` e o plugin Gradle do Google Services — veja [firebase-setup.md](docs/product/firebase-setup.md). `firebase_options.dart` só será necessário se iOS/Web entrarem no escopo.

## Qualidade

```bash
cd app
dart format --set-exit-if-changed lib test
flutter analyze
flutter test                              # inclui goldens (macOS)
python3 ../scripts/diff_screens.py        # diff spec ↔ captura (requer Pillow)
```

Os goldens de splash, onboarding, home e configurações são gerados/verificados no macOS (`flutter test --update-goldens test/goldens` para regenerar). A comparação com os protótipos fica em `docs/product/pixel-perfect-audit.md`.

## Como contribuir

1. Leia o plano, o design system e os ADRs antes de propor mudanças.
2. Cada atividade do plano define uma **validação objetiva** e um **entregável** — uma atividade só é concluída quando ambos são aceitos.
3. Decisões arquiteturais devem ser registradas como um novo ADR, nunca apenas em conversas.
4. Use os tokens do `DESIGN.md` como única fonte de cores, tipografia e espaçamento.
5. Abra uma issue para discutir mudanças de escopo e envie pull requests com a validação correspondente executada.