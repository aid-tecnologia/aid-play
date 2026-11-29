import 'package:aid_play/core/database/app_database.dart';
import 'package:aid_play/features/favorites/data/favorites_local_source.dart';
import 'package:aid_play/features/favorites/data/favorites_repository_impl.dart';
import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'fakes/memory_database.dart';
import 'fakes/memory_sources.dart';

FavoriteChannel _favorite(String id, DateTime date, [String? name]) =>
    FavoriteChannel(
      id: id,
      name: name ?? 'Canal $id',
      logo: 'https://example.invalid/$id.png',
      createdAt: date,
    );

void main() {
  late MemoryDatabase db;
  late SqliteFavoritesLocalSource source;

  setUp(() async {
    db = MemoryDatabase();
    await AppDatabase.createSchema(db);
    source = SqliteFavoritesLocalSource(db);
  });

  test('adiciona, lista e remove com unicidade por channel_id', () async {
    await source.add(_favorite('a', DateTime.utc(2026, 1, 1), 'Antigo'));
    await source.add(_favorite('a', DateTime.utc(2026, 2, 1), 'Atualizado'));
    await source.add(_favorite('b', DateTime.utc(2026, 3, 1)));

    final all = await source.all();
    expect(all, hasLength(2));
    expect(all.map((item) => item.id), ['b', 'a']);
    expect(all.lastWhere((item) => item.id == 'a').name, 'Atualizado');
    expect(db.insertAlgorithms, everyElement(ConflictAlgorithm.replace));

    expect(await source.isFavorite('a'), isTrue);
    await source.remove('a');
    expect(await source.isFavorite('a'), isFalse);

    await source.clear();
    expect(await source.all(), isEmpty);
  });

  test('replaceAll troca o conteúdo sem duplicar canais', () async {
    await source.add(_favorite('a', DateTime.utc(2026, 1, 1)));
    await source.replaceAll([
      _favorite('a', DateTime.utc(2026, 2, 1), 'Novo A'),
      _favorite('c', DateTime.utc(2026, 3, 1)),
    ]);

    final all = await source.all();
    expect(all, hasLength(2));
    expect(all.lastWhere((item) => item.id == 'a').name, 'Novo A');
  });

  test('modelo serializa e desserializa', () {
    final favorite = _favorite('a', DateTime.utc(2026, 1, 1));
    expect(FavoriteChannel.fromJson(favorite.toJson()), favorite);
    expect(favorite.channelId, 'a');
  });

  test('repositório emite a lista atualizada após mutações', () async {
    final repository = FavoriteRepositoryImpl(MemoryFavoritesLocalSource());
    addTearDown(repository.dispose);
    final changes = <List<FavoriteChannel>>[];
    final subscription = repository.watchAll().listen(changes.add);
    addTearDown(subscription.cancel);

    await repository.add(_favorite('a', DateTime.utc(2026, 1, 1)));
    await repository.remove('a');
    await pumpEventQueue();

    expect(changes, hasLength(3));
    expect(changes.first, isEmpty, reason: 'estado inicial emitido ao escutar');
    expect(changes[1], hasLength(1));
    expect(changes.last, isEmpty);
    expect(await repository.all(), isEmpty);
  });
}
