import 'package:aid_play/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/memory_database.dart';

void main() {
  test('cria tabelas, chave primária e índice na versão 1', () async {
    final db = MemoryDatabase();

    await AppDatabase.createSchema(db);

    expect(db.statements, hasLength(3));
    final favoritesDdl = db.statements.first;
    expect(favoritesDdl, contains('CREATE TABLE IF NOT EXISTS favorites'));
    expect(favoritesDdl, contains('channel_id TEXT PRIMARY KEY'));
    expect(favoritesDdl, contains('name TEXT NOT NULL'));
    expect(favoritesDdl, contains('logo TEXT NOT NULL'));
    expect(favoritesDdl, contains('created_at TEXT NOT NULL'));

    final historyDdl = db.statements[1];
    expect(historyDdl, contains('CREATE TABLE IF NOT EXISTS watch_history'));
    expect(historyDdl, contains('id INTEGER PRIMARY KEY AUTOINCREMENT'));
    expect(historyDdl, contains('watched_at TEXT NOT NULL'));

    final indexDdl = db.statements[2];
    expect(indexDdl, contains('CREATE INDEX IF NOT EXISTS'));
    expect(indexDdl, contains(AppDatabase.watchHistoryIndex));
    expect(indexDdl, contains('watch_history(channel_id, watched_at)'));
  });

  test('migração é idempotente e rollback remove índice e tabelas', () async {
    final db = MemoryDatabase();

    await AppDatabase.migrate(db, 0, 1);
    await AppDatabase.migrate(db, 1, 1);

    expect(
      db.statements.where((sql) => sql.contains('CREATE TABLE')).length,
      4,
      reason: 'reaplicar a migração não duplica tabelas',
    );
    expect(
      db.statements.where((sql) => sql.contains('CREATE INDEX')).length,
      2,
    );

    await AppDatabase.rollback(db);

    expect(
      db.statements,
      contains('DROP INDEX IF EXISTS ${AppDatabase.watchHistoryIndex}'),
    );
    expect(
      db.statements,
      contains('DROP TABLE IF EXISTS ${AppDatabase.watchHistoryTable}'),
    );
    expect(
      db.statements,
      contains('DROP TABLE IF EXISTS ${AppDatabase.favoritesTable}'),
    );
    expect(db.tables, isEmpty);
  });
}
