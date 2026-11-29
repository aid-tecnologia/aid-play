import 'package:shared_preferences/shared_preferences.dart';

/// Wrapper fino sobre SharedPreferences (Fase 4).
/// Usa as mesmas chaves do `OnboardingRepository`, que continua dono da flag
/// `onboarding_completed` — este wrapper apenas expõe leitura/escrita genérica.
class AppPreferences {
  const AppPreferences(this._preferences);

  factory AppPreferences.create(SharedPreferences preferences) =>
      AppPreferences(preferences);

  final SharedPreferences _preferences;

  String? getString(String key) => _preferences.getString(key);

  Future<bool> setString(String key, String value) =>
      _preferences.setString(key, value);

  bool? getBool(String key) => _preferences.getBool(key);

  Future<bool> setBool(String key, bool value) =>
      _preferences.setBool(key, value);

  int? getInt(String key) => _preferences.getInt(key);

  Future<bool> setInt(String key, int value) => _preferences.setInt(key, value);

  Future<bool> remove(String key) => _preferences.remove(key);
}
