import 'dart:io';
import 'dart:ui' show Size;

import 'package:aid_play/features/home/presentation/home_screen.dart';
import 'package:aid_play/features/onboarding/presentation/onboarding_screen.dart';
import 'package:aid_play/features/settings/presentation/settings_screen.dart';
import 'package:aid_play/features/splash/presentation/splash_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/pump_app.dart';

/// Golden tests das telas estáveis (item 6 do plano em
/// `docs/product/pixel-perfect-audit.md`): splash, onboarding, home e
/// configurações, na mesma superfície das capturas (1080×2400 @3x).
///
/// **Somente macOS**: goldens dependem da renderização da plataforma
/// (fontes e antialiasing), então são gerados e verificados no macOS de
/// desenvolvimento. No CI (Linux) os testes são pulados — a comparação
/// spec↔captura fica no `scripts/diff_screens.py`.
///
/// Regenerar: `flutter test --update-goldens test/goldens`.
void main() {
  final skipOutsideMacOS = !Platform.isMacOS;

  setUp(() {
    // Sem isso o platform channel de versão não existe no teste e o splash
    // renderiza apenas "v • AID Tecnologia".
    PackageInfo.setMockInitialValues(
      appName: 'AID Play',
      packageName: 'com.aidtecnologia.aid_play',
      version: '1.0.1',
      buildNumber: '2',
      buildSignature: '',
    );
  });

  Future<void> useCaptureSurface(WidgetTester tester) async {
    // Mesma superfície das capturas do emulador (1080×2400 @420dpi = 2.625).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
  }

  testWidgets('splash', (tester) async {
    await useCaptureSurface(tester);
    await pumpApp(tester, location: '/splash');
    // Antes da navegação (1400 ms) e após um ciclo do timer de status
    // (350 ms): quadro determinístico do loader.
    await tester.pump(const Duration(milliseconds: 800));
    await expectLater(
      find.byType(SplashScreen),
      matchesGoldenFile('goldens/splash.png'),
    );
    // Deixa o timer de navegação disparar (senão fica pendente no teardown).
    await tester.pump(const Duration(milliseconds: 1400));
    await settle(tester);
  }, skip: skipOutsideMacOS);

  testWidgets('onboarding', (tester) async {
    await useCaptureSurface(tester);
    await pumpApp(tester, location: '/onboarding');
    await settle(tester);
    await expectLater(
      find.byType(OnboardingScreen),
      matchesGoldenFile('goldens/onboarding.png'),
    );
  }, skip: skipOutsideMacOS);

  testWidgets('home', (tester) async {
    await useCaptureSurface(tester);
    await pumpApp(tester, location: '/');
    await settle(tester);
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home.png'),
    );
  }, skip: skipOutsideMacOS);

  testWidgets('settings', (tester) async {
    await useCaptureSurface(tester);
    await pumpApp(tester, location: '/settings');
    await settle(tester);
    await expectLater(
      find.byType(SettingsScreen),
      matchesGoldenFile('goldens/settings.png'),
    );
  }, skip: skipOutsideMacOS);
}
