import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/memory_community_repositories.dart';

void main() {
  group('Denúncias (5.8)', () {
    test('uma denúncia por usuário e alvo, com status registrado', () async {
      final repository = MemoryReportRepository(currentUserId: 'user-a');

      final first = await repository.create(
        targetType: ReportTargetTypes.comment,
        targetId: 'comment-1',
        reason: ReportReasons.inappropriate,
        description: 'Linguagem ofensiva',
      );
      final second = await repository.create(
        targetType: ReportTargetTypes.comment,
        targetId: 'comment-1',
        reason: ReportReasons.spam,
      );

      expect(repository.items, hasLength(1));
      expect(second.id, first.id);
      expect(second.reason, ReportReasons.inappropriate);
      expect(second.description, 'Linguagem ofensiva');
      expect(second.status, ReportStatuses.open);
      expect(second.isOpen, isTrue);
    });

    test('o mesmo alvo pode ser denunciado por usuários distintos', () async {
      final repository = MemoryReportRepository(currentUserId: 'user-a');
      await repository.create(
        targetType: ReportTargetTypes.channel,
        targetId: 'channel-1',
        reason: ReportReasons.brokenStream,
      );

      repository.currentUserId = 'user-b';
      await repository.create(
        targetType: ReportTargetTypes.channel,
        targetId: 'channel-1',
        reason: ReportReasons.spam,
      );

      expect(repository.items, hasLength(2));
      expect(repository.items.map((report) => report.userId).toSet(), {
        'user-a',
        'user-b',
      });
    });

    test('alvos e usuários diferentes não colidem', () async {
      final repository = MemoryReportRepository(currentUserId: 'user-a');
      await repository.create(
        targetType: ReportTargetTypes.comment,
        targetId: 'comment-1',
        reason: ReportReasons.spam,
      );
      await repository.create(
        targetType: ReportTargetTypes.comment,
        targetId: 'comment-2',
        reason: ReportReasons.spam,
      );
      await repository.create(
        targetType: ReportTargetTypes.stream,
        targetId: 'comment-1',
        reason: ReportReasons.brokenStream,
      );

      expect(repository.items, hasLength(3));
    });

    test('listMine retorna apenas as próprias denúncias', () async {
      final repository = MemoryReportRepository(currentUserId: 'user-a');
      await repository.create(
        targetType: ReportTargetTypes.channel,
        targetId: 'channel-1',
        reason: ReportReasons.spam,
      );
      repository.currentUserId = 'user-b';
      await repository.create(
        targetType: ReportTargetTypes.channel,
        targetId: 'channel-1',
        reason: ReportReasons.other,
      );

      final mine = await repository.listMine();
      expect(mine, hasLength(1));
      expect(mine.single.userId, 'user-b');
      final previous = await repository.findMine(
        targetType: ReportTargetTypes.channel,
        targetId: 'channel-1',
      );
      expect(previous?.userId, 'user-b');
    });

    test('sem login a denúncia lança exceção amigável', () async {
      final repository = MemoryReportRepository();
      repository.currentUserId = null;

      expect(
        repository.create(
          targetType: ReportTargetTypes.comment,
          targetId: 'comment-1',
          reason: ReportReasons.spam,
        ),
        throwsA(isA<CommunityAuthException>()),
      );
    });
  });
}
