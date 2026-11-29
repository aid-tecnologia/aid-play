import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Banco local do usuário (Fase 4): favoritos e histórico vivem no dispositivo
/// até a migração única para o Supabase (ADR-003).
class AppDatabase {
  AppDatabase(this.database);

  /// Construtor para testes com um `Database` em memória/fake.
  factory AppDatabase.fromDatabase(Database database) => AppDatabase(database);

  static const fileName = 'aid_play_user.db';
  static const version = 1;

  static const favoritesTable = 'favorites';
  static const watchHistoryTable = 'watch_history';
  static const watchHistoryIndex = 'idx_watch_history_channel_watched_at';

  final Database database;

  /// Abre (ou cria) o banco. [directory] permite apontar para um diretório
  /// temporário em testes; em produção usa `getApplicationDocumentsDirectory()`.
  static Future<AppDatabase> open({String? directory}) async {
    final path = directory ?? (await getApplicationDocumentsDirectory()).path;
    final db = await openDatabase(
      p.join(path, fileName),
      version: version,
      onCreate: (database, version) => createSchema(database, version),
      onUpgrade: migrate,
      onDowngrade: (database, from, to) async {
        // Recria o schema ao reduzir a versão — não há dados legados para preservar.
        await rollback(database);
        await createSchema(database, to);
      },
    );
    return AppDatabase(db);
  }

  /// Alias legível usado pelos providers.
  static Future<AppDatabase> create() => open();

  /// DDL da versão 1. `IF NOT EXISTS` torna a criação idempotente.
  static Future<void> createSchema(
    DatabaseExecutor db, [
    int version = 1,
  ]) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS favorites (
        channel_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        logo TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS watch_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        channel_id TEXT NOT NULL,
        name TEXT NOT NULL,
        logo TEXT NOT NULL,
        watched_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS $watchHistoryIndex
      ON watch_history(channel_id, watched_at)
    ''');
  }

  /// Migração incremental: hoje apenas garante o schema da versão 1.
  /// O parâmetro [version] existe para tornar a rotina testável e extensível.
  static Future<void> migrate(
    DatabaseExecutor db,
    int oldVersion,
    int newVersion,
  ) async {
    if (newVersion >= 1) {
      await createSchema(db, newVersion);
    }
  }

  /// Remove os objetos criados por [createSchema]. Usado em testes/rollback.
  static Future<void> rollback(DatabaseExecutor db) async {
    await db.execute('DROP INDEX IF EXISTS $watchHistoryIndex');
    await db.execute('DROP TABLE IF EXISTS $watchHistoryTable');
    await db.execute('DROP TABLE IF EXISTS $favoritesTable');
  }

  /// Fecha a conexão. Não use o objeto depois disso.
  Future<void> close() => database.close();
}
