import 'package:aid_play/core/theme/app_theme.dart';
import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/features/auth/presentation/email_verification_screen.dart';
import 'package:aid_play/features/auth/presentation/forgot_password_screen.dart';
import 'package:aid_play/features/auth/presentation/sign_in_screen.dart';
import 'package:aid_play/features/auth/presentation/sign_up_screen.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_repository.dart';

Widget _authApp(FakeAuthRepository repository, String location) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox(key: Key('home-screen')),
      ),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(path: '/sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, _) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const SizedBox(key: Key('profile-screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(
      theme: AppTheme.dark,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  FakeAuthRepository repository,
  String location,
) async {
  await tester.pumpWidget(_authApp(repository, location));
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  final button = find.byKey(const Key('auth-primary-button'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  testWidgets('login inválido mostra erro e não navega', (tester) async {
    await _pump(tester, repository, '/sign-in');

    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'viewer@aidplay.tv',
    );
    await tester.enterText(
      find.byKey(const Key('sign-in-password')),
      'senha-errada',
    );
    await _submit(tester);

    expect(find.byKey(const Key('auth-error-banner')), findsOneWidget);
    expect(find.text('E-mail ou senha inválidos'), findsOneWidget);
    expect(find.byKey(const Key('home-screen')), findsNothing);
    expect(repository.currentUser(), isNull);
  });

  testWidgets('login válido abre a home', (tester) async {
    await _pump(tester, repository, '/sign-in');

    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'viewer@aidplay.tv',
    );
    await tester.enterText(
      find.byKey(const Key('sign-in-password')),
      'Senha123!',
    );
    await _submit(tester);

    expect(find.byKey(const Key('home-screen')), findsOneWidget);
    expect(repository.currentUser()!.email, 'viewer@aidplay.tv');
  });

  testWidgets('cadastro exige termos e abre a verificação', (tester) async {
    await _pump(tester, repository, '/sign-up');

    await tester.enterText(
      find.byKey(const Key('sign-up-name')),
      'Nova Viewer',
    );
    await tester.enterText(
      find.byKey(const Key('sign-up-email')),
      'nova@aidplay.tv',
    );
    await tester.enterText(
      find.byKey(const Key('sign-up-password')),
      'Senha123!',
    );
    await _submit(tester);

    expect(find.byKey(const Key('auth-error-banner')), findsOneWidget);
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await _submit(tester);

    expect(find.text('Verificar e-mail'), findsWidgets);
    expect(repository.currentUser()!.email, 'nova@aidplay.tv');
    expect(repository.currentUser()!.emailVerified, isFalse);
  });

  testWidgets('recuperação mostra checkEmail após envio', (tester) async {
    await _pump(tester, repository, '/forgot-password');

    await tester.enterText(
      find.byKey(const Key('forgot-email')),
      'viewer@aidplay.tv',
    );
    await _submit(tester);

    expect(find.byKey(const Key('check-email-card')), findsOneWidget);
    expect(find.text('Verifique seu e-mail'), findsOneWidget);
    expect(repository.resetRequests, ['viewer@aidplay.tv']);
  });

  testWidgets('verificação reenvia e-mail e libera a home', (tester) async {
    await repository.signUp('nova@aidplay.tv', 'Senha123!', 'Nova Viewer');
    await _pump(tester, repository, '/verify-email');

    await tester.tap(find.widgetWithText(TextButton, 'Reenviar'));
    await tester.pump();

    expect(repository.resends, ['nova@aidplay.tv']);
    expect(
      find.text('Enviamos um link de verificação para o seu e-mail'),
      findsWidgets,
    );

    await _submit(tester);
    expect(find.byKey(const Key('home-screen')), findsNothing);
    expect(find.byKey(const Key('auth-error-banner')), findsOneWidget);

    repository.markVerified();
    await tester.pump();
    await _submit(tester);

    expect(find.byKey(const Key('home-screen')), findsOneWidget);
  });

  testWidgets('verificação aceita código OTP de 6 dígitos', (tester) async {
    await repository.signUp('otp@aidplay.tv', 'Senha123!', 'OTP Viewer');
    await _pump(tester, repository, '/verify-email');

    await tester.enterText(
      find.byKey(const Key('verification-code-field')),
      '123456',
    );
    await _submit(tester);

    expect(repository.verifiedCodes, ['otp@aidplay.tv:123456']);
    expect(find.byKey(const Key('home-screen')), findsOneWidget);
  });
}
