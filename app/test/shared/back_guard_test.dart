import 'package:aid_play/core/theme/app_theme.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/back_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(String initialLocation) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/a',
        builder: (_, _) => const BackGuard(
          fallbackLocation: '/b',
          child: Scaffold(body: Text('A')),
        ),
      ),
      GoRoute(
        path: '/b',
        builder: (_, _) => const Scaffold(body: Text('B')),
      ),
      GoRoute(
        path: '/c',
        builder: (_, _) => const BackGuard(child: Scaffold(body: Text('C'))),
      ),
    ],
  );

  return MaterialApp.router(
    theme: AppTheme.dark,
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  testWidgets('voltar com fallback navega em vez de fechar o app', (
    tester,
  ) async {
    await tester.pumpWidget(_app('/a'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('voltar sem fallback pede confirmação antes de sair', (
    tester,
  ) async {
    await tester.pumpWidget(_app('/c'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
  });
}
