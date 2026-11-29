import 'package:aid_play/core/preferences/app_preferences.dart';
import 'package:aid_play/core/storage/onboarding_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'theme': 'dark',
      'launch_count': 2,
    });
  });

  test('lê e persiste valores após reinício do app', () async {
    final preferences = await SharedPreferences.getInstance();
    final app = AppPreferences(preferences);

    expect(app.getString('theme'), 'dark');
    expect(app.getInt('launch_count'), 2);
    expect(app.getBool('onboarding_completed'), isTrue);
    expect(app.getBool('ausente'), isNull);

    await app.setString('theme', 'light');
    await app.setBool('feature_x', true);
    await app.setInt('launch_count', 3);

    // Simula o reinício: nova instância lendo o mesmo armazenamento.
    final restarted = await SharedPreferences.getInstance();
    final appRestarted = AppPreferences.create(restarted);
    expect(appRestarted.getString('theme'), 'light');
    expect(appRestarted.getBool('feature_x'), isTrue);
    expect(appRestarted.getInt('launch_count'), 3);
  });

  test('coexiste com OnboardingRepository sem alterar sua flag', () async {
    final preferences = await SharedPreferences.getInstance();
    final app = AppPreferences(preferences);
    final onboarding = OnboardingRepository(preferences);

    expect(onboarding.isCompleted(), isTrue);
    await app.setString('outra_chave', 'valor');
    await onboarding.complete();

    expect(app.getBool('onboarding_completed'), isTrue);
    expect(OnboardingRepository(preferences).isCompleted(), isTrue);
    expect(app.getString('outra_chave'), 'valor');
  });
}
