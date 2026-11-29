import 'package:aid_play/app.dart';
import 'package:aid_play/core/router/app_router.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_catalog.dart';
import 'helpers/fake_video_player.dart';

import 'package:aid_play/features/player/application/player_providers.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  String location = '/',
  bool withCatalog = true,
  List<dynamic> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues(const {});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appRouterProvider.overrideWithValue(
          createAppRouter(initialLocation: location),
        ),
        if (withCatalog)
          catalogRepositoryProvider.overrideWith(
            (ref) async => FakeCatalogRepository(),
          ),
        ...overrides,
      ],
      child: const AidPlayApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('splash navega para onboarding quando não concluído', (
    tester,
  ) async {
    await pumpApp(tester, location: '/splash');
    await tester.pump(const Duration(milliseconds: 1400));
    await settle(tester);

    expect(find.text('TV ao vivo, do seu jeito'), findsOneWidget);
  });

  testWidgets('onboarding conclui e abre a navegação principal', (
    tester,
  ) async {
    await pumpApp(tester, location: '/onboarding');

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await settle(tester);
    }
    await settle(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Início'), findsWidgets);
  });

  testWidgets('navegação inferior oferece as cinco abas', (tester) async {
    await pumpApp(tester);

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Explorar'), findsWidgets);
    expect(find.text('Favoritos'), findsWidgets);
    expect(find.text('Histórico'), findsWidgets);
    expect(find.text('Perfil'), findsWidgets);
  });

  testWidgets('home mostra seções e abre detalhes do canal', (tester) async {
    await pumpApp(tester);
    await settle(tester);

    expect(find.text('Destaques ao vivo'), findsOneWidget);
    expect(find.text('Canais populares'), findsOneWidget);
    expect(find.text('Globo'), findsWidgets);

    await tester.tap(find.text('Globo').first);
    await settle(tester);
    expect(find.text('Detalhes do canal'), findsOneWidget);
  });

  testWidgets('explore filtra resultados pela busca', (tester) async {
    await pumpApp(tester, location: '/explore');
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'CNN');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);

    expect(find.text('CNN International'), findsWidgets);
    expect(find.text('Globo'), findsNothing);
  });

  testWidgets('detalhes do canal exibem as transmissões', (tester) async {
    await pumpApp(tester, location: '/channel/Globo.br');
    await settle(tester);

    expect(find.text('Detalhes do canal'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Globo HD'), 200);
    await settle(tester);
    expect(find.text('Globo HD'), findsOneWidget);
    expect(find.text('Assistir ao vivo'), findsWidgets);
  });

  testWidgets('estado vazio é exibido quando não há canais', (tester) async {
    await pumpApp(tester, location: '/category/inexistente');
    await settle(tester);

    expect(
      find.text('inexistente'),
      findsOneWidget,
      reason: 'AppBar da lista filtrada',
    );
    expect(find.text('Nada por aqui'), findsOneWidget);
  });

  testWidgets('player exibe identificação do canal e controles', (
    tester,
  ) async {
    final port = FakeVideoPlayerPort();
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);

    expect(find.text('Player ao vivo'), findsOneWidget);
    expect(find.text('Globo'), findsWidgets);
    expect(find.textContaining('Fonte 1'), findsWidgets);
    expect(find.byKey(const Key('fake-video-view')), findsOneWidget);
  });

  testWidgets('player alterna play e pause', (tester) async {
    final port = FakeVideoPlayerPort();
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);

    await tester.tap(find.byIcon(Icons.pause_rounded).first);
    await tester.pump();
    expect(port.isPlaying, isFalse);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
    await tester.pump();
    expect(port.isPlaying, isTrue);
  });

  testWidgets('player entra em tela cheia e permite sair', (tester) async {
    final port = FakeVideoPlayerPort();
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);

    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await settle(tester);
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsWidgets);

    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded).first);
    await settle(tester);
    expect(find.text('Fontes de transmissão'), findsOneWidget);
  });

  testWidgets('player mostra erro e tenta a próxima fonte', (tester) async {
    final port = FakeVideoPlayerPort(failFirstSource: true);
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await tester.pump();

    expect(find.text('Fonte indisponível'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);

    expect(port.preparedUrls.length, greaterThanOrEqualTo(2));
    expect(find.textContaining('Fonte 2'), findsWidgets);
  });
}
