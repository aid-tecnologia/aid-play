import 'package:sqflite/sqflite.dart';

import '../domain/favorite_channel.dart';

/// Persistência local dos favoritos. Unicidade garantida por `channel_id`.
abstract interface class FavoritesLocalSource {
  Future<void> add(FavoriteChannel favorite);

  Future<void> remove(String channelId);

  Future<List<FavoriteChannel>> all();

  Future<bool> isFavorite(String channelId);

  Future<void> clear();

  Future<void> replaceAll(List<FavoriteChannel> favorites);
}

class SqliteFavoritesLocalSource implements FavoritesLocalSource {
  const SqliteFavoritesLocalSource(this._db);

  static const table = 'favorites';

  final DatabaseExecutor _db;

  @override
  Future<void> add(FavoriteChannel favorite) async {
    // INSERT OR REPLACE: readicionar um canal atualiza nome/logo/data.
    await _db.insert(table, {
      'channel_id': favorite.id,
      'name': favorite.name,
      'logo': favorite.logo,
      'created_at': favorite.createdAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> remove(String channelId) async {
    await _db.delete(table, where: 'channel_id = ?', whereArgs: [channelId]);
  }

  @override
  Future<List<FavoriteChannel>> all() async {
    final rows = await _db.query(
      table,
      orderBy: 'created_at DESC, channel_id ASC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<bool> isFavorite(String channelId) async {
    final rows = await _db.query(
      table,
      columns: ['channel_id'],
      where: 'channel_id = ?',
      whereArgs: [channelId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> clear() async {
    await _db.delete(table);
  }

  @override
  Future<void> replaceAll(List<FavoriteChannel> favorites) async {
    await clear();
    for (final favorite in favorites) {
      await add(favorite);
    }
  }

  FavoriteChannel _fromRow(Map<String, Object?> row) => FavoriteChannel(
    id: row['channel_id'] as String,
    name: row['name'] as String? ?? '',
    logo: row['logo'] as String? ?? '',
    createdAt:
        DateTime.tryParse(row['created_at'] as String? ?? '') ??
        DateTime.utc(1970),
  );
}
