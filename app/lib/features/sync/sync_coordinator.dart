import '../../core/preferences/app_preferences.dart';
import '../favorites/domain/favorite_channel.dart';
import '../favorites/domain/favorite_repository.dart';
import '../history/domain/history_entry.dart';
import '../history/domain/history_repository.dart';
import 'reconciliation.dart';

/// Resultado da migração única (ADR-003), também usado para avisar o usuário
/// quando houve conflito na reconciliação.
class SyncMigrationResult {
  const SyncMigrationResult({
    required this.alreadyMigrated,
    required this.favoritesCount,
    required this.historyCount,
    required this.ratingsCount,
    required this.hadConflicts,
    this.migratedAt,
  });

  final bool alreadyMigrated;
  final int favoritesCount;
  final int historyCount;
  final int ratingsCount;
  final bool hadConflicts;
  final DateTime? migratedAt;
}

/// Rotina de reconciliação preparada, **não ativada** nesta fase.
///
/// Chamada manual:
/// ```dart
/// final coordinator = SyncCoordinator(
///   preferences: prefs,
///   favorites: favoritesRepo,
///   history: historyRepo,
///   remoteFavorites: ..., // virá do Supabase na Fase 5
/// );
/// await coordinator.migrate();
/// ```
///
/// A integração Supabase (leitura/escrita remota e avaliações/comentários)
/// será feita na Fase 5. Aqui as listas remotas são injetadas pelo chamador e
/// a flag `sync_migrated_at` garante que a migração ocorra uma única vez.
class SyncCoordinator {
  const SyncCoordinator({
    required this.preferences,
    required this.favorites,
    required this.history,
    this.remoteFavorites = const <FavoriteChannel>[],
    this.remoteHistory = const <HistoryEntry>[],
    this.remoteRatings = const <RatingSnapshot>[],
  });

  static const syncMigratedAtKey = 'sync_migrated_at';

  final AppPreferences preferences;
  final FavoriteRepository favorites;
  final HistoryRepository history;
  final List<FavoriteChannel> remoteFavorites;
  final List<HistoryEntry> remoteHistory;
  final List<RatingSnapshot> remoteRatings;

  /// `true` quando a migração única já foi concluída neste dispositivo.
  bool get isMigrated => preferences.getString(syncMigratedAtKey) != null;

  /// Reconcilia e grava o resultado localmente, uma única vez.
  /// [force] permite repetir manualmente (útil em testes/recuperação).
  Future<SyncMigrationResult> migrate({
    bool force = false,
    DateTime? now,
    List<FavoriteChannel>? remoteFavoritesOverride,
    List<HistoryEntry>? remoteHistoryOverride,
    List<RatingSnapshot>? remoteRatingsOverride,
  }) async {
    final effectiveFavorites = remoteFavoritesOverride ?? remoteFavorites;
    final effectiveHistory = remoteHistoryOverride ?? remoteHistory;
    final effectiveRatings = remoteRatingsOverride ?? remoteRatings;

    if (isMigrated && !force) {
      return SyncMigrationResult(
        alreadyMigrated: true,
        favoritesCount: 0,
        historyCount: 0,
        ratingsCount: 0,
        hadConflicts: false,
        migratedAt: DateTime.tryParse(
          preferences.getString(syncMigratedAtKey) ?? '',
        ),
      );
    }

    final localFavorites = await favorites.all();
    final localHistory = await history.all();

    final mergedFavorites = reconcileFavorites(
      localFavorites,
      effectiveFavorites,
    );
    final mergedHistory = reconcileHistory(localHistory, effectiveHistory);
    // A Fase 4 não persiste avaliações localmente; o resultado é devolvido
    // ao chamador para a integração da Fase 5.
    final mergedRatings = reconcileRatings(
      const <RatingSnapshot>[],
      effectiveRatings,
    );

    await favorites.replaceAll(mergedFavorites);
    await history.replaceAll(mergedHistory);

    final migratedAt = (now ?? DateTime.now()).toUtc();
    await preferences.setString(
      syncMigratedAtKey,
      migratedAt.toIso8601String(),
    );

    return SyncMigrationResult(
      alreadyMigrated: false,
      favoritesCount: mergedFavorites.length,
      historyCount: mergedHistory.length,
      ratingsCount: mergedRatings.length,
      hadConflicts:
          _favoritesConflict(localFavorites, effectiveFavorites) ||
          _historyConflict(localHistory, effectiveHistory) ||
          _ratingsConflict(effectiveRatings),
      migratedAt: migratedAt,
    );
  }

  bool _favoritesConflict(
    List<FavoriteChannel> local,
    List<FavoriteChannel> remote,
  ) {
    final remoteById = {for (final item in remote) item.id: item};
    return local.any((item) {
      final other = remoteById[item.id];
      return other != null && other.createdAt != item.createdAt;
    });
  }

  bool _historyConflict(List<HistoryEntry> local, List<HistoryEntry> remote) {
    final remoteByChannel = {for (final item in remote) item.channelId: item};
    return local.any((item) {
      final other = remoteByChannel[item.channelId];
      return other != null && other.watchedAt != item.watchedAt;
    });
  }

  bool _ratingsConflict(List<RatingSnapshot> remote) {
    final byId = <String, RatingSnapshot>{};
    for (final item in remote) {
      final current = byId[item.id];
      if (current != null && current.updatedAt != item.updatedAt) return true;
      byId[item.id] = item;
    }
    return false;
  }
}
