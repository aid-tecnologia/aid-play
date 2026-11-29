import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'onboarding_repository.dart';

final sharedPreferencesProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);

final onboardingRepositoryProvider = FutureProvider<OnboardingRepository>((
  ref,
) async {
  final preferences = await ref.watch(sharedPreferencesProvider.future);
  return OnboardingRepository(preferences);
});
