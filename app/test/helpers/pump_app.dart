import 'package:aid_play/app.dart';
import 'package:aid_play/core/router/app_router.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/features/favorites/data/favorites_providers.dart';
import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/history/data/history_providers.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';
import 'package:aid_play/features/player/application/player_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/local/fakes/memory_sources.dart';
import 'fake_catalog.dart';

final testFavorites = MemoryFavoritesLocalSource();
final testHistory = MemoryHistoryLocalSource();

/// Harness compartilhado dos widget tests: app real com catálogo fake e
/// fontes locais em memória (sem SQLite, rede ou path_provider).
Future<void> pumpApp(
  WidgetTester tester, {
  String location = '/',
  bool withCatalog = true,
  bool heroPreview = false,
  List<dynamic> overrides = const [],
  List<FavoriteChannel> favorites = const [],
  List<HistoryEntry> history = const [],
}) async {
  SharedPreferences.setMockInitialValues(const {});
  testFavorites.items.clear();
  testHistory.entries.clear();
  for (final favorite in favorites) {
    testFavorites.items[favorite.id] = favorite;
  }
  testHistory.entries.addAll(history);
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
        favoritesLocalSourceProvider.overrideWith((ref) async => testFavorites),
        historyLocalSourceProvider.overrideWith((ref) async => testHistory),
        // Sem prévia de vídeo nos testes por padrão: evita abrir um controller
        // real (goldens determinísticos). Ver ADR-011.
        heroPreviewEnabledProvider.overrideWithValue(heroPreview),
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

/// Toca no play do pôster da tela de canal (play por toque, ADR-011).
Future<void> startPlayback(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
  await tester.pump();
  await settle(tester);
}
