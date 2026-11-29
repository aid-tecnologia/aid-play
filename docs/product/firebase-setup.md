# Configuração do Firebase (Fase 0)

O aplicativo usa **Firebase Crashlytics + Analytics** (ADR-007). O código de inicialização já está em `app/lib/core/telemetry/app_telemetry.dart` e degrada sem quebrar o app enquanto o Firebase não estiver configurado.

## 1. Onde colocar o `google-services.json`

O projeto usa um único arquivo em:

```text
app/android/app/google-services.json
```

Ele contém um `client` para cada flavor:

- `com.aidtecnologia.aid_play` (prod)
- `com.aidtecnologia.aid_play.dev` (dev)

Se preferir isolar por flavor, use `app/android/app/src/dev/google-services.json` e `app/android/app/src/prod/google-services.json` com um `client` cada.

### Como obter no Firebase Console

1. Crie/selecione o projeto em <https://console.firebase.google.com>.
2. **Project Settings → Your apps → Android → Register app**.
3. Registre **os dois** packages:
   - `com.aidtecnologia.aid_play.dev` (desenvolvimento)
   - `com.aidtecnologia.aid_play` (produção)
4. Baixe o `google-services.json` gerado e coloque nos caminhos indicados acima.

O arquivo não contém segredo — é configuração pública do Firebase — e pode ser versionado. Se preferir não versionar, adicione `google-services.json` ao `.gitignore`.

## 2. Aplicar o plugin Gradle

Em `app/android/settings.gradle.kts`, dentro de `plugins { ... }`:

```kotlin
id("com.google.gms.google-services") version "4.4.2" apply false
```

Em `app/android/app/build.gradle.kts`, no bloco `plugins { ... }`:

```kotlin
id("com.google.gms.google-services")
```

## 3. Inicialização no Dart

Para Android, **`Firebase.initializeApp()` sem argumentos já funciona**: o plugin lê as opções do `google-services.json`. Não é obrigatório gerar `firebase_options.dart` neste momento.

Se depois você adicionar iOS/Web, aí sim execute:

```bash
flutterfire configure --project=<id-do-projeto-firebase> --platforms=android,ios
```

e troque em `app/lib/bootstrap.dart`:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

## 4. Validação

```bash
cd app
flutter clean
flutter pub get
flutter run --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file=env.dev.json
```

Nos logs, a mensagem `Firebase indisponível; telemetria desativada` deve desaparecer. O aviso `Missing google_app_id` do Analytics também deve sumir, e os crashes passam a aparecer no painel do Crashlytics.

**Validado em 29/11/2026** no dispositivo M8 4G (Android 10/API 29): `FirebaseCrashlytics: Initializing Firebase Crashlytics 21.1.0 for com.aidtecnologia.aid_play.dev` e `FA: App measurement initialized` — sem mensagens de indisponibilidade.
