import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Telemetria com Firebase Crashlytics + Analytics (ADR-007).
///
/// Nenhum evento contém PII, e-mail ou `user_id` — apenas identificadores
/// públicos de canal e dados agregados de reprodução.
class AppTelemetry {
  const AppTelemetry._();

  static bool _enabled = false;

  static bool get enabled => _enabled;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      _enabled = true;
    } catch (error) {
      debugPrint('Firebase indisponível; telemetria desativada: $error');
      return;
    }

    FlutterError.onError = (details) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      kReleaseMode,
    );
  }

  static Future<void> logEvent(
    String name, [
    Map<String, Object> parameters = const <String, Object>{},
  ]) async {
    if (!_enabled) return;
    await FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: parameters,
    );
  }
}
