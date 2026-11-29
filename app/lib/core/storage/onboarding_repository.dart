import 'package:shared_preferences/shared_preferences.dart';

/// Flag de onboarding concluído (Fase 2).
class OnboardingRepository {
  const OnboardingRepository(this._preferences);

  factory OnboardingRepository.create(SharedPreferences preferences) =>
      OnboardingRepository(preferences);

  static const _key = 'onboarding_completed';

  final SharedPreferences _preferences;

  bool isCompleted() => _preferences.getBool(_key) ?? false;

  Future<void> complete() => _preferences.setBool(_key, true);
}
