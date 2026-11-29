import 'package:aid_play/features/favorites/data/favorites_local_source.dart';
import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/history/data/history_local_source.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';

/// Fonte de favoritos em memória, para testar repositórios sem SQLite.
class MemoryFavoritesLocalSource implements FavoritesLocalSource {
  final Map<String, FavoriteChannel> items = <String, FavoriteChannel>{};

  @override
  Future<void> add(FavoriteChannel favorite) async {
    items[favorite.id] = favorite;
  }

  @override
  Future<void> remove(String channelId) async {
    items.remove(channelId);
  }

  @override
  Future<List<FavoriteChannel>> all() async {
    final result = items.values.toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return result;
  }

  @override
  Future<bool> isFavorite(String channelId) async =>
      items.containsKey(channelId);

  @override
  Future<void> clear() async {
    items.clear();
  }

  @override
  Future<void> replaceAll(List<FavoriteChannel> favorites) async {
    items
      ..clear()
      ..addEntries(favorites.map((item) => MapEntry(item.id, item)));
  }
}

/// Fonte de histórico em memória, para testar repositórios sem SQLite.
class MemoryHistoryLocalSource implements HistoryLocalSource {
  final List<HistoryEntry> entries = <HistoryEntry>[];

  @override
  Future<void> record(HistoryEntry entry) async {
    entries.add(entry);
  }

  @override
  Future<List<HistoryEntry>> recent([int limit = 20]) async =>
      (await all()).take(limit).toList();

  @override
  Future<List<HistoryEntry>> all() async {
    final result = List<HistoryEntry>.from(entries)
      ..sort((a, b) {
        final byDate = b.watchedAt.compareTo(a.watchedAt);
        return byDate != 0 ? byDate : a.channelId.compareTo(b.channelId);
      });
    return result;
  }

  @override
  Future<HistoryEntry?> last() async {
    final sorted = await all();
    return sorted.isEmpty ? null : sorted.first;
  }

  @override
  Future<void> clear() async {
    entries.clear();
  }

  @override
  Future<int> count() async => entries.length;

  @override
  Future<void> replaceAll(List<HistoryEntry> values) async {
    entries
      ..clear()
      ..addAll(values);
  }
}
