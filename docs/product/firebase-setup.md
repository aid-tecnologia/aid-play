# Configuração do Firebase (Fase 0)

O aplicativo usa **Firebase Crashlytics + Analytics** conforme ADR-007. O código de inicialização já está em `app/lib/core/telemetry/app_telemetry.dart` e degrada gracefully quando o Firebase não está configurado.

## Pendência

Para ativar a telemetria no Android são necessários artefatos do projeto Firebase, que não são versionados:

1. `app/android/app/google-services.json` — baixado em *Firebase Console → Configurações do projeto → Seus apps → Android*.
2. `app/lib/firebase_options.dart` — gerado pelo FlutterFire CLI:

```bash
flutterfire configure --project=<id-do-projeto-firebase> --platforms=android
```

3. Aplicar o plugin Gradle do Google Services em `app/android/app/build.gradle.kts`:

```kotlin
plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}
```

e adicionar o classpath em `app/android/build.gradle.kts`:

```kotlin
buildscript {
    dependencies {
        classpath("com.google.gms:google-services:4.4.2")
    }
}
```

4. Ajustar `bootstrap.dart` para passar as opções geradas:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

## Privacidade

Nenhum evento de Analytics contém PII, e-mail ou `user_id`. Apenas identificadores públicos de canal e métricas agregadas de reprodução, conforme ADR-007.
