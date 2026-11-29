import 'package:aid_play/core/preferences/app_preferences.dart';
import 'package:aid_play/features/favorites/data/favorites_repository_impl.dart';
import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/history/data/history_repository_impl.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';
import 'package:aid_play/features/sync/reconciliation.dart';
import 'package:aid_play/features/sync/sync_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/memory_sources.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('migra uma vez, reconcilia e grava a flag', () async {
    final favorites = FavoriteRepositoryImpl(MemoryFavoritesLocalSource());
    final history = HistoryRepositoryImpl(MemoryHistoryLocalSource());
    addTearDown(favorites.dispose);
    addTearDown(history.dispose);
    final preferences = AppPreferences(await SharedPreferences.getInstance());
    final when = DateTime.utc(2026, 11, 29);

    final localFavorite = FavoriteChannel(
      id: 'a',
      name: 'Local',
      logo: '',
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final remoteFavorite = FavoriteChannel(
      id: 'a',
      name: 'Remoto',
      logo: '',
      createdAt: DateTime.utc(2026, 2, 1),
    );
    final localHistory = HistoryEntry(
      channelId: 'a',
      name: 'A',
      logo: '',
      watchedAt: DateTime.utc(2026, 1, 1),
    );
    final remoteHistory = HistoryEntry(
      channelId: 'b',
      name: 'B',
      logo: '',
      watchedAt: DateTime.utc(2026, 3, 1),
    );

    await favorites.add(localFavorite);
    await history.record(localHistory);

    final coordinator = SyncCoordinator(
      preferences: preferences,
      favorites: favorites,
      history: history,
      remoteFavorites: [remoteFavorite],
      remoteHistory: [remoteHistory],
      remoteRatings: [
        RatingSnapshot(id: 'a', score: 5, updatedAt: DateTime.utc(2026, 2, 1)),
      ],
    );

    expect(coordinator.isMigrated, isFalse);
    final result = await coordinator.migrate(now: when);

    expect(result.alreadyMigrated, isFalse);
    expect(result.hadConflicts, isTrue);
    expect(result.favoritesCount, 1);
    expect(result.historyCount, 2);
    expect(result.ratingsCount, 1);
    expect(result.migratedAt, when);
    expect(
      preferences.getString(SyncCoordinator.syncMigratedAtKey),
      when.toIso8601String(),
    );
    expect(coordinator.isMigrated, isTrue);

    final storedFavorites = await favorites.all();
    expect(storedFavorites.single.name, 'Remoto');
    expect((await history.all()).map((item) => item.channelId), ['b', 'a']);

    final second = await coordinator.migrate();
    expect(second.alreadyMigrated, isTrue);
    expect(await favorites.all(), storedFavorites);

    // Repetir forçadamente também não duplica dados (idempotência).
    final forced = await coordinator.migrate(force: true);
    expect(forced.alreadyMigrated, isFalse);
    expect(await favorites.all(), storedFavorites);
    expect(await history.count(), 2);
  });

  test('sem conflito e sem dados locais não inventa registros', () async {
    final favorites = FavoriteRepositoryImpl(MemoryFavoritesLocalSource());
    final history = HistoryRepositoryImpl(MemoryHistoryLocalSource());
    addTearDown(favorites.dispose);
    addTearDown(history.dispose);
    final preferences = AppPreferences(await SharedPreferences.getInstance());

    final coordinator = SyncCoordinator(
      preferences: preferences,
      favorites: favorites,
      history: history,
    );

    final result = await coordinator.migrate();

    expect(result.hadConflicts, isFalse);
    expect(result.favoritesCount, 0);
    expect(result.historyCount, 0);
    expect(coordinator.isMigrated, isTrue);
  });
}
