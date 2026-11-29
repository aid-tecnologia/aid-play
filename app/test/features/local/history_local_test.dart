import 'package:aid_play/core/database/app_database.dart';
import 'package:aid_play/features/history/data/history_local_source.dart';
import 'package:aid_play/features/history/data/history_repository_impl.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'fakes/memory_database.dart';
import 'fakes/memory_sources.dart';

HistoryEntry _entry(String channelId, DateTime date) => HistoryEntry(
  channelId: channelId,
  name: 'Canal $channelId',
  logo: '',
  watchedAt: date,
);

void main() {
  late MemoryDatabase db;
  late SqliteHistoryLocalSource source;

  setUp(() async {
    db = MemoryDatabase();
    await AppDatabase.createSchema(db);
    source = SqliteHistoryLocalSource(db);
  });

  test(
    'registra, lê, conta e limpa o histórico em ordem decrescente',
    () async {
      expect(await source.count(), 0);
      expect(await source.last(), isNull);

      await source.record(_entry('a', DateTime.utc(2026, 1, 1)));
      await source.record(_entry('b', DateTime.utc(2026, 3, 1)));
      await source.record(_entry('c', DateTime.utc(2026, 2, 1)));

      final all = await source.all();
      expect(all.map((item) => item.channelId), ['b', 'c', 'a']);
      expect((await source.recent(2)).map((item) => item.channelId), [
        'b',
        'c',
      ]);
      expect(await source.count(), 3);
      expect(db.insertAlgorithms, everyElement(ConflictAlgorithm.replace));

      await source.clear();
      expect(await source.count(), 0);
      expect(await source.all(), isEmpty);
    },
  );

  test('last() retorna o canal assistido mais recentemente', () async {
    await source.record(_entry('antigo', DateTime.utc(2026, 1, 1)));
    await source.record(_entry('recente', DateTime.utc(2026, 11, 29, 12)));

    expect((await source.last())?.channelId, 'recente');
  });

  test('modelo serializa e desserializa', () {
    final entry = _entry('a', DateTime.utc(2026, 1, 1)).copyWith(id: 7);
    expect(HistoryEntry.fromJson(entry.toJson()), entry);
  });

  test(
    'repositório emite histórico limitado para "continuar assistindo"',
    () async {
      final repository = HistoryRepositoryImpl(MemoryHistoryLocalSource());
      addTearDown(repository.dispose);
      final changes = <List<HistoryEntry>>[];
      final subscription = repository.watchRecent(1).listen(changes.add);
      addTearDown(subscription.cancel);

      await repository.record(_entry('a', DateTime.utc(2026, 1, 1)));
      await repository.record(_entry('b', DateTime.utc(2026, 2, 1)));
      await pumpEventQueue();

      expect(changes, hasLength(3));
      expect(
        changes.first,
        isEmpty,
        reason: 'estado inicial emitido ao escutar',
      );
      expect(changes.last.single.channelId, 'b');
      expect((await repository.last())?.channelId, 'b');
      expect(await repository.count(), 2);
    },
  );
}
