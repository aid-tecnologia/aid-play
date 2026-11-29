import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/ratings/domain/rating.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/memory_community_repositories.dart';

void main() {
  group('Avaliações (5.6)', () {
    test(
      'uma avaliação por usuário/canal, com média e contagem corretas',
      () async {
        final repository = MemoryRatingRepository(currentUserId: 'user-a');

        await repository.upsert(channelId: 'channel-1', score: 5);
        repository.currentUserId = 'user-b';
        await repository.upsert(channelId: 'channel-1', score: 3);
        repository.currentUserId = 'user-c';
        await repository.upsert(channelId: 'channel-1', score: 4);

        final ratings = await repository.listByChannel('channel-1');
        final summary = await repository.summary('channel-1');

        expect(ratings, hasLength(3));
        expect(summary.count, 3);
        expect(summary.average, closeTo(4.0, 0.0001));
        expect(summary.formattedAverage, '4.0');
        expect(summary.distribution, {1: 0, 2: 0, 3: 1, 4: 1, 5: 1});
        expect(summary.percentage(5), closeTo(1 / 3, 0.0001));
      },
    );

    test('atualizar a própria nota substitui em vez de duplicar', () async {
      final repository = MemoryRatingRepository(currentUserId: 'user-a');

      await repository.upsert(channelId: 'channel-1', score: 2);
      final first = await repository.upsert(channelId: 'channel-1', score: 5);

      expect(repository.items, hasLength(1));
      expect(repository.items.single.score, 5);
      expect(first.id, repository.items.single.id);
      expect((await repository.summary('channel-1')).average, 5);
    });

    test('nota fora de 1..5 é rejeitada', () async {
      final repository = MemoryRatingRepository(currentUserId: 'user-a');

      expect(
        repository.upsert(channelId: 'channel-1', score: 6),
        throwsArgumentError,
      );
      expect(
        repository.upsert(channelId: 'channel-1', score: 0),
        throwsArgumentError,
      );
      expect(repository.items, isEmpty);
    });

    test('sem login a escrita lança exceção amigável', () async {
      final repository = MemoryRatingRepository();
      repository.currentUserId = null;

      expect(
        repository.upsert(channelId: 'channel-1', score: 5),
        throwsA(isA<CommunityAuthException>()),
      );
    });

    test('exclusão só funciona para a própria avaliação', () async {
      final repository = MemoryRatingRepository(currentUserId: 'user-a');
      final rating = await repository.upsert(channelId: 'channel-1', score: 4);

      repository.currentUserId = 'user-b';
      expect(
        repository.delete(rating.id),
        throwsA(isA<CommunityPermissionException>()),
      );
      expect(repository.items, hasLength(1));

      repository.currentUserId = 'user-a';
      await repository.delete(rating.id);
      expect(repository.items, isEmpty);
    });

    test('stream emite o estado inicial e atualiza após escrita', () async {
      final repository = MemoryRatingRepository(currentUserId: 'user-a');
      await repository.upsert(channelId: 'channel-1', score: 3);

      final emissions = <List<Rating>>[];
      final subscription = repository
          .watchByChannel('channel-1')
          .listen(emissions.add);
      await pumpEventQueue();
      await repository.upsert(channelId: 'channel-1', score: 5);
      await pumpEventQueue();

      expect(emissions.length, greaterThanOrEqualTo(2));
      expect(emissions.first.single.score, 3);
      expect(emissions.last.single.score, 5);
      await subscription.cancel();
    });
  });
}
