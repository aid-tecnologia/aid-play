import 'package:aid_play/features/comments/domain/comment.dart';
import 'package:aid_play/features/comments/domain/comment_repository.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:aid_play/features/reports/domain/report_repository.dart';

import '../domain/community_exceptions.dart';
import '../domain/rating.dart';
import '../domain/rating_repository.dart';

/// Implementações vazias usadas quando o app roda sem Supabase configurado
/// (builds dev/sem `env.json`, testes de widget). Mantêm a UI funcional em
/// modo somente leitura e transformam escritas em pedido de login.
class UnavailableRatingRepository implements RatingRepository {
  const UnavailableRatingRepository();

  @override
  Stream<List<Rating>> watchByChannel(String channelId) =>
      Stream<List<Rating>>.value(const <Rating>[]);

  @override
  Future<List<Rating>> listByChannel(String channelId) async =>
      const <Rating>[];

  @override
  Future<List<Rating>> listMine(String userId) async => const <Rating>[];

  @override
  Future<RatingSummary> summary(String channelId) async =>
      RatingSummary.fromRatings(const <Rating>[]);

  @override
  Future<Map<String, RatingSummary>> allSummaries() async =>
      const <String, RatingSummary>{};

  @override
  Future<Rating> upsert({required String channelId, required int score}) =>
      throw const CommunityAuthException();

  @override
  Future<void> delete(String ratingId) => throw const CommunityAuthException();
}

class UnavailableCommentRepository implements CommentRepository {
  const UnavailableCommentRepository();

  @override
  Stream<List<Comment>> watchByChannel(String channelId) =>
      Stream<List<Comment>>.value(const <Comment>[]);

  @override
  Future<List<Comment>> listByChannel(String channelId) async =>
      const <Comment>[];

  @override
  Future<List<Comment>> listMine(String userId) async => const <Comment>[];

  @override
  Future<Comment> create({
    required String channelId,
    required String content,
  }) => throw const CommunityAuthException();

  @override
  Future<Comment> update({required String id, required String content}) =>
      throw const CommunityAuthException();

  @override
  Future<void> delete(String id) => throw const CommunityAuthException();

  @override
  Future<void> report({
    required String commentId,
    required String reason,
    String? description,
  }) => throw const CommunityAuthException();
}

class UnavailableReportRepository implements ReportRepository {
  const UnavailableReportRepository();

  @override
  Stream<List<Report>> watchMine() =>
      Stream<List<Report>>.value(const <Report>[]);

  @override
  Future<List<Report>> listMine() async => const <Report>[];

  @override
  Future<Report?> findMine({
    required String targetType,
    required String targetId,
  }) async => null;

  @override
  Future<Report> create({
    required String targetType,
    required String targetId,
    required String reason,
    String? description,
  }) => throw const CommunityAuthException();
}
