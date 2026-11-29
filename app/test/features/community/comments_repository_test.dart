import 'package:aid_play/features/comments/domain/comment.dart';
import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/memory_community_repositories.dart';

void main() {
  group('Comentários (5.7)', () {
    test('publicar, editar e excluir o próprio comentário', () async {
      final repository = MemoryCommentRepository(currentUserId: 'user-a');

      final created = await repository.create(
        channelId: 'channel-1',
        content: '  Ótima transmissão  ',
      );
      expect(created.content, 'Ótima transmissão');
      expect(created.status, CommentStatus.visible);

      final updated = await repository.update(
        id: created.id,
        content: 'Áudio sincronizado',
      );
      expect(updated.content, 'Áudio sincronizado');
      expect(updated.updatedAt.isAfter(created.updatedAt), isTrue);

      await repository.delete(updated.id);
      expect(repository.items, isEmpty);
    });

    test('editar e excluir comentário alheio são negados', () async {
      final repository = MemoryCommentRepository(currentUserId: 'user-a');
      final other = await repository.create(
        channelId: 'channel-1',
        content: 'Comentário do outro usuário',
      );

      repository.currentUserId = 'user-b';
      expect(
        repository.update(id: other.id, content: 'Sequestro'),
        throwsA(isA<CommunityPermissionException>()),
      );
      expect(
        repository.delete(other.id),
        throwsA(isA<CommunityPermissionException>()),
      );

      expect(repository.items.single.content, 'Comentário do outro usuário');
      expect(repository.items.single.userId, 'user-a');
    });

    test('somente comentários visíveis aparecem na listagem', () async {
      final repository = MemoryCommentRepository(currentUserId: 'user-a');
      await repository.create(channelId: 'channel-1', content: 'Visível');
      final now = DateTime.utc(2026, 11, 29);
      repository.seed(
        Comment(
          id: 'hidden',
          userId: 'user-b',
          channelId: 'channel-1',
          content: 'Oculto pela moderação',
          status: CommentStatus.hidden,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final visible = await repository.listByChannel('channel-1');
      expect(visible, hasLength(1));
      expect(visible.single.content, 'Visível');
    });

    test(
      'denúncia delegada ao ReportRepository usa o comentário como alvo',
      () async {
        final reports = MemoryReportRepository(currentUserId: 'user-b');
        final comments = MemoryCommentRepository(
          currentUserId: 'user-b',
          reportRepository: reports,
        );
        final comment = await comments.create(
          channelId: 'channel-1',
          content: 'Spam',
        );

        await comments.report(
          commentId: comment.id,
          reason: ReportReasons.spam,
          description: 'Anúncio repetido',
        );
        await comments.report(
          commentId: comment.id,
          reason: ReportReasons.other,
        );

        expect(reports.items, hasLength(1));
        expect(reports.items.single.userId, 'user-b');
        expect(reports.items.single.targetType, ReportTargetTypes.comment);
        expect(reports.items.single.targetId, comment.id);
        expect(reports.items.single.reason, ReportReasons.spam);
        expect(reports.items.single.status, ReportStatuses.open);
      },
    );

    test('sem login criar/editar lança exceção amigável', () async {
      final repository = MemoryCommentRepository(currentUserId: 'user-a');
      final comment = await repository.create(
        channelId: 'channel-1',
        content: '-publicado-',
      );
      repository.currentUserId = null;

      expect(
        repository.create(channelId: 'channel-1', content: 'x'),
        throwsA(isA<CommunityAuthException>()),
      );
      expect(
        repository.update(id: comment.id, content: 'x'),
        throwsA(isA<CommunityAuthException>()),
      );
    });
  });
}
