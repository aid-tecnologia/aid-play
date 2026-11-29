# Ambientes e comandos

O aplicativo usa Flutter flavors (`dev` e `prod`) e recebe configurações por `--dart-define`. Nenhuma credencial é versionada — use `app/env.example` como modelo.

## Executar

```bash
cd app
flutter pub get

flutter run --flavor dev -t lib/main_dev.dart \
  --dart-define=SUPABASE_URL=https://<projeto>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>

flutter run --flavor prod -t lib/main_prod.dart \
  --dart-define=SUPABASE_URL=https://<projeto>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

## Compilar

```bash
flutter build apk --flavor dev -t lib/main_dev.dart
flutter build appbundle --release --flavor prod -t lib/main_prod.dart
```

O `applicationId` de `dev` é `com.aidtecnologia.aid_play.dev`; o de `prod` é `com.aidtecnologia.aid_play`.

## Validação local

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```
