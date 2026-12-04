# AID Play — aplicativo Flutter

Aplicativo Android do AID Play. A visão do produto, a arquitetura, os ADRs e o plano de implementação ficam na [raiz do repositório](../README.md); este diretório contém apenas o código Flutter.

## Requisitos

- Flutter **3.50.1** (canal stable) e Dart compatível
- Android SDK com um dispositivo/emulador configurado
- `env.dev.json` / `env.prod.json` copiados de `env.example.json` (não versionados)

## Executar

```bash
flutter pub get

flutter run --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file=env.dev.json
```

Para o flavor de produção, troque `dev` por `prod` e use `lib/main_prod.dart`. Detalhes em [ambientes e comandos](../docs/product/environment.md).

## Testes e análise

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

Os goldens de splash, onboarding, home e configurações são verificados apenas no macOS; regenere com `flutter test --update-goldens test/goldens`. O diff contra os protótipos usa `python3 ../scripts/diff_screens.py` (requer Pillow).

## Estrutura

```text
lib/
├── core/         # config, banco, navegação, router, preferências, storage,
│                 # sync, telemetria e tema (tokens do DESIGN.md)
├── features/     # um diretório por feature (domain/data/application/presentation)
├── l10n/         # textos pt-BR (ARB gerado)
├── shared/       # providers, widgets e utilitários reutilizáveis
├── app.dart      # MaterialApp + tema
├── bootstrap.dart
├── main.dart
├── main_dev.dart
└── main_prod.dart
```

O player fica atrás de `VideoPlayerPort` (`features/player/domain`); o Android usa um fork local em `plugins/video_player_android` para fallback de decodificador (ADR-005). A persistência do catálogo é SQLite e os dados locais (favoritos, histórico, ajustes) usam SharedPreferences.