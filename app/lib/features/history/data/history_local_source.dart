import 'package:sqflite/sqflite.dart';

import '../domain/history_entry.dart';

/// Persistência local do histórico. Sempre ordenado por `watched_at DESC`.
abstract interface class HistoryLocalSource {
  Future<void> record(HistoryEntry entry);

  Future<List<HistoryEntry>> recent([int limit = 20]);

  /// Todos os eventos — usado pela reconciliação, sem limite de paginação.
  Future<List<HistoryEntry>> all();

  Future<HistoryEntry?> last();

  Future<void> clear();

  Future<int> count();

  Future<void> replaceAll(List<HistoryEntry> entries);
}

class SqliteHistoryLocalSource implements HistoryLocalSource {
  const SqliteHistoryLocalSource(this._db);

  static const table = 'watch_history';
  static const order = 'watched_at DESC, id DESC';

  final DatabaseExecutor _db;

  @override
  Future<void> record(HistoryEntry entry) async {
    await _db.insert(table, {
      'id': entry.id,
      'channel_id': entry.channelId,
      'name': entry.name,
      'logo': entry.logo,
      'watched_at': entry.watchedAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<HistoryEntry>> recent([int limit = 20]) async {
    final rows = await _db.query(table, orderBy: order, limit: limit);
    return rows.map(_fromRow).toList();
  }

  @override
  Future<List<HistoryEntry>> all() async {
    final rows = await _db.query(table, orderBy: order);
    return rows.map(_fromRow).toList();
  }

  @override
  Future<HistoryEntry?> last() async {
    final rows = await _db.query(table, orderBy: order, limit: 1);
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  @override
  Future<void> clear() async {
    await _db.delete(table);
  }

  @override
  Future<int> count() async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS total FROM $table');
    return (rows.first['total'] as int?) ?? 0;
  }

  @override
  Future<void> replaceAll(List<HistoryEntry> entries) async {
    await clear();
    for (final entry in entries) {
      await record(entry);
    }
  }

  HistoryEntry _fromRow(Map<String, Object?> row) => HistoryEntry(
    id: row['id'] as int?,
    channelId: row['channel_id'] as String? ?? '',
    name: row['name'] as String? ?? '',
    logo: row['logo'] as String? ?? '',
    watchedAt:
        DateTime.tryParse(row['watched_at'] as String? ?? '') ??
        DateTime.utc(1970),
  );
}
