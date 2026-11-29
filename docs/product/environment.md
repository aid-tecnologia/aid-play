# Ambientes e comandos

O aplicativo usa Flutter flavors (`dev` e `prod`) e recebe configurações por `--dart-define-from-file`. Nenhuma credencial é versionada: copie `app/env.example.json` para `app/env.dev.json` / `app/env.prod.json` e preencha. O padrão `app/env.*.json` está no `.gitignore`.

## Executar

```bash
cd app
flutter pub get

flutter run --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file=env.dev.json

flutter run --flavor prod -t lib/main_prod.dart \
  --dart-define-from-file=env.prod.json
```

## Compilar

```bash
flutter build apk --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file=env.dev.json

flutter build appbundle --release --flavor prod -t lib/main_prod.dart \
  --dart-define-from-file=env.prod.json
```

O `applicationId` de `dev` é `com.aidtecnologia.aid_play.dev`; o de `prod` é `com.aidtecnologia.aid_play`.

## Credenciais do Supabase

Em *Project Settings → API*:

- **Project URL** e **publishable key** (ou a anon key legada) vão no arquivo JSON de ambiente.
- A publishable key é pública por design e é protegida por RLS — é a única chave que o aplicativo usa.
- **Nunca** coloque no aplicativo a *direct connection string* com senha do Postgres, nem a `service_role` key. A service_role fica apenas em Edge Functions e CI (ADR-004, ADR-008).
- Para aplicar migrations na Fase 5: `supabase link --project-ref <ref>` e `supabase db push`.

## Validação local

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```
