import 'package:aid_play/features/favorites/data/favorites_providers.dart';
import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/favorites/domain/favorite_repository.dart';
import 'package:aid_play/features/history/data/history_providers.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';
import 'package:aid_play/features/history/domain/history_repository.dart';
import 'package:aid_play/features/sync/reconciliation.dart';
import 'package:aid_play/features/sync/sync_coordinator.dart';
import 'package:aid_play/features/sync/sync_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Aplica ADR-003 com dados remotos do Supabase após o login.
///
/// A migração é única (flag `sync_migrated_at`); `force: true` permite
/// repetir sem duplicar porque a reconciliação é idempotente.
class UserSyncService {
  const UserSyncService({
    required this.client,
    required this.coordinator,
    required this.favorites,
    required this.history,
  });

  final SupabaseClient client;
  final SyncCoordinator coordinator;
  final FavoriteRepository favorites;
  final HistoryRepository history;

  Future<SyncMigrationResult> migrate({bool force = false}) async {
    final user = client.auth.currentUser;
    if (user == null) {
      return coordinator.migrate(force: force);
    }

    final remoteFavorites = await _remoteFavorites(user.id);
    final remoteHistory = await _remoteHistory(user.id);

    final result = await coordinator.migrate(
      force: force,
      remoteFavoritesOverride: remoteFavorites,
      remoteHistoryOverride: remoteHistory,
    );

    final localFavorites = await favorites.all();
    final localHistory = await history.all();
    final localById = {for (final item in localFavorites) item.id: item};
    final remoteFavoritesWithMeta = remoteFavorites.map((item) {
      final local = localById[item.id];
      return local == null
          ? item
          : item.copyWith(name: local.name, logo: local.logo);
    }).toList();
    final mergedFavorites = reconcileFavorites(
      localFavorites,
      remoteFavoritesWithMeta,
    );
    final mergedHistory = reconcileHistory(localHistory, remoteHistory);

    // A reconciliação local (ADR-003) deve ser a fonte da verdade do dispositivo.
    await favorites.replaceAll(mergedFavorites);
    await history.replaceAll(mergedHistory);

    await _upsertFavorites(user.id, mergedFavorites);
    await _upsertHistory(user.id, mergedHistory);
    return result;
  }

  Future<List<FavoriteChannel>> _remoteFavorites(String userId) async {
    final rows = await client
        .from('favorites')
        .select('channel_id,created_at')
        .eq('user_id', userId);
    return rows
        .map(
          (row) => FavoriteChannel(
            id: row['channel_id'] as String,
            name: '',
            logo: '',
            createdAt: DateTime.parse(row['created_at'] as String),
          ),
        )
        .toList();
  }

  Future<List<HistoryEntry>> _remoteHistory(String userId) async {
    final rows = await client
        .from('watch_history')
        .select('channel_id,watched_at')
        .eq('user_id', userId);
    return rows
        .map(
          (row) => HistoryEntry(
            channelId: row['channel_id'] as String,
            name: '',
            logo: '',
            watchedAt: DateTime.parse(row['watched_at'] as String),
          ),
        )
        .toList();
  }

  Future<void> _upsertFavorites(
    String userId,
    List<FavoriteChannel> items,
  ) async {
    if (items.isEmpty) return;
    await client
        .from('favorites')
        .upsert(
          items
              .map(
                (item) => {
                  'user_id': userId,
                  'channel_id': item.id,
                  'created_at': item.createdAt.toIso8601String(),
                },
              )
              .toList(),
          onConflict: 'user_id,channel_id',
        );
  }

  Future<void> _upsertHistory(String userId, List<HistoryEntry> items) async {
    if (items.isEmpty) return;
    await client
        .from('watch_history')
        .upsert(
          items
              .map(
                (item) => {
                  'user_id': userId,
                  'channel_id': item.channelId,
                  'watched_at': item.watchedAt.toIso8601String(),
                },
              )
              .toList(),
          onConflict: 'user_id,channel_id',
        );
  }
}

final userSyncServiceProvider = FutureProvider<UserSyncService>((ref) async {
  final coordinator = await ref.watch(syncCoordinatorProvider.future);
  final favorites = await ref.watch(favoriteRepositoryProvider.future);
  final history = await ref.watch(historyRepositoryProvider.future);
  return UserSyncService(
    client: Supabase.instance.client,
    coordinator: coordinator,
    favorites: favorites,
    history: history,
  );
});
