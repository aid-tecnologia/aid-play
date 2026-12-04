import 'package:aid_play/core/theme/app_colors.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';

import 'helpers/fake_video_player.dart';
import 'helpers/pump_app.dart';

import 'package:aid_play/features/player/application/player_providers.dart';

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
      await tester.tap(find.byKey(const Key('onboarding-continue')));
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

  testWidgets('home mostra assistidos recentemente', (tester) async {
    await pumpApp(
      tester,
      history: [
        HistoryEntry(
          channelId: 'globo',
          name: 'Globo',
          logo: '',
          watchedAt: DateTime.utc(2026, 11, 30, 12),
        ),
      ],
    );
    await settle(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
    await settle(tester);

    expect(find.byKey(const Key('recently-watched-section')), findsOneWidget);
    expect(find.text('Globo'), findsWidgets);
  });

  testWidgets('hero da home reproduz a prévia do destaque', (tester) async {
    final port = FakeVideoPlayerPort();
    await pumpApp(
      tester,
      location: '/',
      heroPreview: true,
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);

    expect(port.preparedUrls, isNotEmpty);
    expect(port.volume, 0, reason: 'prévia é muda');
    expect(find.byKey(const Key('fake-video-view')), findsOneWidget);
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

  testWidgets('explorar volta ao filtro Todos', (tester) async {
    await pumpApp(tester, location: '/explore');
    await settle(tester);

    // Sem filtro: os dois canais do catálogo fake.
    expect(find.textContaining('2 canais encontrados'), findsOneWidget);

    // Filtra por país dos EUA: só a CNN (pill com nome legível).
    await tester.tap(
      find.widgetWithText(FilterChip, '🇺🇸 United States').first,
    );
    await settle(tester);
    expect(find.textContaining('1 canais encontrados'), findsOneWidget);

    // "Todos" da linha de país limpa o filtro (bug de copyWith com nulos).
    await tester.tap(find.widgetWithText(FilterChip, 'Todos').at(1));
    await settle(tester);
    expect(find.textContaining('2 canais encontrados'), findsOneWidget);
  });

  testWidgets('explorar mostra só a lupa do campo (sem busca na AppBar)', (
    tester,
  ) async {
    await pumpApp(tester, location: '/explore');
    await settle(tester);

    // Só o prefixIcon do TextField; a AppBar não repete o ícone (ADR-011).
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
  });

  testWidgets('pills de filtro mostram nomes legíveis e todas as facetas', (
    tester,
  ) async {
    // 6 valores em cada eixo: o 6º prova que não há mais corte em 5.
    await pumpApp(
      tester,
      location: '/explore',
      overrides: [
        catalogFacetsProvider.overrideWith(
          (ref) async => const CatalogFacets(
            categories: {
              'news': 6,
              'sports': 5,
              'movies': 4,
              'music': 3,
              'kids': 2,
              'culture': 1,
            },
            countries: {'br': 6, 'us': 5, 'pt': 4, 'fr': 3, 'de': 2, 'it': 1},
            languages: {
              'por': 6,
              'eng': 5,
              'spa': 4,
              'fra': 3,
              'deu': 2,
              'ita': 1,
            },
          ),
        ),
        catalogLabelsProvider.overrideWith(
          (ref) async => const CatalogLabels(
            categories: {
              'news': 'News',
              'sports': 'Sports',
              'movies': 'Movies',
              'music': 'Music',
              'kids': 'Kids',
              'culture': 'Culture',
            },
            countries: {
              'br': 'Brazil',
              'us': 'United States',
              'pt': 'Portugal',
              'fr': 'France',
              'de': 'Germany',
              'it': 'Italy',
            },
            countryFlags: {'br': '🇧🇷', 'us': '🇺🇸'},
            languages: {
              'por': 'Portuguese',
              'eng': 'English',
              'spa': 'Spanish',
              'fra': 'French',
              'deu': 'German',
              'ita': 'Italian',
            },
          ),
        ),
      ],
    );
    await settle(tester);

    // Último valor de categoria (antes cortado) já cabe na linha.
    expect(find.widgetWithText(FilterChip, 'Culture'), findsOneWidget);

    // País e idioma: arrasta cada linha até o 6º valor provar que o corte saiu.
    await tester.drag(find.byType(ListView).at(1), const Offset(-500, 0));
    await settle(tester);
    expect(find.widgetWithText(FilterChip, '🇮🇹 Italy'), findsOneWidget);

    await tester.drag(find.byType(ListView).at(2), const Offset(-500, 0));
    await settle(tester);
    expect(find.widgetWithText(FilterChip, 'Italian'), findsOneWidget);
  });

  testWidgets('detalhes do canal exibem as transmissões', (tester) async {
    await pumpApp(tester, location: '/channel/Globo.br');
    await settle(tester);

    expect(find.text('Detalhes do canal'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Globo HD').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(find.textContaining('Globo HD'), findsWidgets);
  });

  testWidgets('canal sem fonte aparece marcado como indisponível', (
    tester,
  ) async {
    const semFonte = CatalogChannel(
      id: 'SemFonte.br',
      name: 'Canal sem fonte',
      country: 'br',
      languages: ['por'],
      categories: ['general'],
      logo: '',
      website: '',
      active: false,
      deprecated: false,
      replacedBy: '',
      lastChecked: null,
    );
    await pumpApp(
      tester,
      location: '/channel/SemFonte.br',
      overrides: [
        channelDetailsProvider('SemFonte.br')
            .overrideWith((ref) async => semFonte),
      ],
    );
    await settle(tester);

    expect(find.text('SEM FONTE'), findsWidgets);
    expect(find.text('Transmissão indisponível'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_rounded), findsWidgets);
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

  testWidgets('lista de categoria refiltra no lugar (sem empilhar telas)', (
    tester,
  ) async {
    await pumpApp(tester, location: '/category/news');
    await settle(tester);

    // Título/hero vêm do filtro da rota, já com nome legível.
    expect(find.text('News'), findsWidgets);
    expect(find.text('CNN International'), findsWidgets);

    // A pill "Todos" limpa o filtro e recarrega a mesma lista.
    await tester.tap(find.widgetWithText(FilterChip, 'Todos').first);
    await settle(tester);

    expect(find.text('Canais ao vivo'), findsWidgets);
    expect(find.text('Globo'), findsWidgets);
    expect(find.text('CNN International'), findsWidgets);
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

    expect(find.text('Detalhes do canal'), findsOneWidget);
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

  testWidgets('player esconde os controles e mostra ao tocar no vídeo', (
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

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byIcon(Icons.pause_rounded), findsNothing);
    expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);

    await tester.tapAt(const Offset(400, 281));
    await tester.pump();
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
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
    // Autoplay dispara o erro da Fonte 1; o fallback vem em ~500 ms.
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Fonte indisponível'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);

    expect(port.preparedUrls.length, greaterThanOrEqualTo(2));
    expect(find.textContaining('Fonte 2'), findsWidgets);
  });

  testWidgets('player volta para fonte anterior quando a última falha', (
    tester,
  ) async {
    final port = FakeVideoPlayerPort(failSecondSource: true);
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);
    final primeira = port.preparedUrls.first;

    await tester.ensureVisible(find.textContaining('Fonte 2').first);
    await tester.pump();
    await tester.tap(find.textContaining('Fonte 2').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);

    expect(port.preparedUrls.length, greaterThanOrEqualTo(3));
    expect(port.preparedUrls.last, primeira);
  });

  testWidgets('favoritos lista e remove itens locais', (tester) async {
    await pumpApp(
      tester,
      location: '/favorites',
      favorites: [
        FavoriteChannel(
          id: 'Globo.br',
          name: 'Globo',
          logo: '',
          createdAt: DateTime.utc(2026, 11, 29),
        ),
      ],
    );
    await settle(tester);

    expect(find.text('Globo'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await settle(tester);
    expect(testFavorites.items, isEmpty);
    expect(find.text('Você ainda não tem favoritos'), findsOneWidget);
  });

  testWidgets('histórico mostra continuar assistindo e limpa', (tester) async {
    await pumpApp(
      tester,
      location: '/history',
      history: [
        HistoryEntry(
          channelId: 'Globo.br',
          name: 'Globo',
          logo: '',
          watchedAt: DateTime.now().toUtc(),
        ),
      ],
    );
    await settle(tester);

    expect(find.text('Continuar assistindo'), findsOneWidget);
    expect(find.text('Globo'), findsWidgets);

    await tester.tap(find.text('Limpar').first);
    await tester.pump();
    await tester.tap(find.text('Limpar').last);
    await settle(tester);
    expect(testHistory.entries, isEmpty);
  });

  testWidgets('histórico usa play violeta de alto contraste', (tester) async {
    await pumpApp(
      tester,
      location: '/history',
      history: [
        HistoryEntry(
          channelId: 'Globo.br',
          name: 'Globo',
          logo: '',
          watchedAt: DateTime.now().toUtc(),
        ),
      ],
    );
    await settle(tester);

    // O IconTheme do ListTile não pode apagar o ícone do play: o botão usa
    // explicitamente primary-container + on-primary-container (spec).
    final play = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.play_arrow_rounded).first,
    );
    expect(
      play.style?.foregroundColor?.resolve(const <WidgetState>{}),
      AppColors.onPrimaryContainer,
    );
    expect(
      play.style?.backgroundColor?.resolve(const <WidgetState>{}),
      AppColors.primaryContainer,
    );
  });

  testWidgets('perfil exibe estatísticas locais e abre configurações', (
    tester,
  ) async {
    await pumpApp(tester, location: '/profile');
    await settle(tester);

    expect(find.text('AID Viewer'), findsOneWidget);
    expect(find.text('Favoritos'), findsWidgets);
  });

  testWidgets('configurações persistem alternância local', (tester) async {
    await pumpApp(tester, location: '/settings');
    await settle(tester);

    final switches = find.byType(SwitchListTile);
    expect(switches, findsWidgets);
    final before = tester.widget<SwitchListTile>(switches.first).value;
    await tester.tap(switches.first);
    await tester.pump();
    final after = tester
        .widget<SwitchListTile>(find.byType(SwitchListTile).first)
        .value;
    expect(after, isNot(before));
  });

  testWidgets('player registra o canal no histórico local', (tester) async {
    final port = FakeVideoPlayerPort();
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);

    expect(testHistory.entries, isNotEmpty);
    expect(testHistory.entries.first.channelId, 'Globo.br');
  });
}
