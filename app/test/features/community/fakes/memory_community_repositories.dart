import 'dart:async';

import 'package:aid_play/features/comments/domain/comment.dart';
import 'package:aid_play/features/comments/domain/comment_repository.dart';
import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/ratings/domain/rating.dart';
import 'package:aid_play/features/ratings/domain/rating_repository.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:aid_play/features/reports/domain/report_repository.dart';

/// Usuário autenticado simulado; `null` reproduz navegação anônima.
mixin MemorySession {
  String? currentUserId;

  String requireUser() {
    final id = currentUserId;
    if (id == null) throw const CommunityAuthException();
    return id;
  }
}

/// Repositório em memória com as mesmas regras do Supabase (UNIQUE e RLS).
class MemoryRatingRepository with MemorySession implements RatingRepository {
  MemoryRatingRepository({String? currentUserId, int seed = 0}) {
    this.currentUserId = currentUserId ?? 'user-a';
    for (var index = 0; index < seed; index++) {
      _ratings.add(
        Rating(
          id: 'seed-$index',
          userId: 'user-$index',
          channelId: 'channel-1',
          score: (index % 5) + 1,
          createdAt: DateTime.utc(2026, 11, 29, 12, index),
          updatedAt: DateTime.utc(2026, 11, 29, 12, index),
        ),
      );
    }
  }

  final List<Rating> _ratings = [];
  final Map<String, StreamController<List<Rating>>> _controllers = {};

  List<Rating> get items => List.unmodifiable(_ratings);

  @override
  Stream<List<Rating>> watchByChannel(String channelId) {
    final controller = _controllers.putIfAbsent(channelId, () {
      return StreamController<List<Rating>>.broadcast(
        onListen: () => _push(channelId, initial: true),
      );
    });
    return controller.stream;
  }

  @override
  Future<List<Rating>> listByChannel(String channelId) async {
    return _ratings.where((rating) => rating.channelId == channelId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Rating>> listMine(String userId) async {
    return _ratings.where((rating) => rating.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<RatingSummary> summary(String channelId) async =>
      RatingSummary.fromRatings(await listByChannel(channelId));

  @override
  Future<Map<String, RatingSummary>> allSummaries() async {
    final grouped = <String, List<Rating>>{};
    for (final rating in _ratings) {
      grouped.putIfAbsent(rating.channelId, () => <Rating>[]).add(rating);
    }
    return {
      for (final entry in grouped.entries)
        entry.key: RatingSummary.fromRatings(entry.value),
    };
  }

  @override
  Future<Rating> upsert({required String channelId, required int score}) async {
    if (score < 1 || score > 5) {
      throw ArgumentError.value(score, 'score', 'nota fora do intervalo');
    }
    final userId = requireUser();
    final now = DateTime.now().toUtc();
    final index = _ratings.indexWhere(
      (rating) => rating.userId == userId && rating.channelId == channelId,
    );
    final rating = Rating(
      id: index >= 0 ? _ratings[index].id : 'rating-${_ratings.length}',
      userId: userId,
      channelId: channelId,
      score: score,
      createdAt: index >= 0 ? _ratings[index].createdAt : now,
      updatedAt: now,
      authorName: 'User $userId',
    );
    if (index >= 0) {
      _ratings[index] = rating;
    } else {
      _ratings.add(rating);
    }
    _push(channelId);
    return rating;
  }

  @override
  Future<void> delete(String ratingId) async {
    final userId = requireUser();
    final index = _ratings.indexWhere(
      (rating) => rating.id == ratingId && rating.userId == userId,
    );
    if (index < 0) throw const CommunityPermissionException();
    final channelId = _ratings.removeAt(index).channelId;
    _push(channelId);
  }

  void _push(String channelId, {bool initial = false}) {
    final controller = _controllers[channelId];
    if (controller == null ||
        controller.isClosed ||
        (!initial && !controller.hasListener)) {
      return;
    }
    controller.add(
      _ratings.where((rating) => rating.channelId == channelId).toList(),
    );
  }
}

/// Comentários em memória: `visible` é o único estado listável e escrita é própria.
class MemoryCommentRepository with MemorySession implements CommentRepository {
  MemoryCommentRepository({String? currentUserId, this.reportRepository}) {
    this.currentUserId = currentUserId ?? 'user-a';
  }

  final List<Comment> _comments = [];
  final Map<String, StreamController<List<Comment>>> _controllers = {};
  final ReportRepository? reportRepository;

  List<Comment> get items => List.unmodifiable(_comments);

  /// Insere diretamente para simular registros já moderados no banco.
  void seed(Comment comment) => _comments.add(comment);

  @override
  Stream<List<Comment>> watchByChannel(String channelId) {
    final controller = _controllers.putIfAbsent(channelId, () {
      return StreamController<List<Comment>>.broadcast(
        onListen: () => _push(channelId, initial: true),
      );
    });
    return controller.stream;
  }

  @override
  Future<List<Comment>> listByChannel(String channelId) async {
    return _comments
        .where(
          (comment) =>
              comment.channelId == channelId &&
              comment.status == CommentStatus.visible,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Comment>> listMine(String userId) async {
    return _comments
        .where(
          (comment) =>
              comment.userId == userId &&
              comment.status == CommentStatus.visible,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Comment> create({
    required String channelId,
    required String content,
  }) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(content, 'content', 'comentário vazio');
    }
    final userId = requireUser();
    final now = DateTime.now().toUtc();
    final comment = Comment(
      id: 'comment-${_comments.length}',
      userId: userId,
      channelId: channelId,
      content: text,
      status: CommentStatus.visible,
      createdAt: now,
      updatedAt: now,
      authorName: 'User $userId',
    );
    _comments.add(comment);
    _push(channelId);
    return comment;
  }

  @override
  Future<Comment> update({required String id, required String content}) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(content, 'content', 'comentário vazio');
    }
    final userId = requireUser();
    final index = _comments.indexWhere(
      (comment) => comment.id == id && comment.userId == userId,
    );
    if (index < 0) throw const CommunityPermissionException();
    final updated = _comments[index].copyWith(
      content: text,
      updatedAt: DateTime.now().toUtc(),
    );
    _comments[index] = updated;
    _push(updated.channelId);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    final userId = requireUser();
    final index = _comments.indexWhere(
      (comment) => comment.id == id && comment.userId == userId,
    );
    if (index < 0) throw const CommunityPermissionException();
    final channelId = _comments.removeAt(index).channelId;
    _push(channelId);
  }

  @override
  Future<void> report({
    required String commentId,
    required String reason,
    String? description,
  }) async {
    final repository = reportRepository;
    if (repository == null) throw StateError('ReportRepository não injetado');
    await repository.create(
      targetType: ReportTargetTypes.comment,
      targetId: commentId,
      reason: reason,
      description: description,
    );
  }

  void _push(String channelId, {bool initial = false}) {
    final controller = _controllers[channelId];
    if (controller == null ||
        controller.isClosed ||
        (!initial && !controller.hasListener)) {
      return;
    }
    controller.add(
      _comments
          .where(
            (comment) =>
                comment.channelId == channelId &&
                comment.status == CommentStatus.visible,
          )
          .toList(),
    );
  }
}

/// Denúncias em memória: UNIQUE (user_id, target_type, target_id).
class MemoryReportRepository with MemorySession implements ReportRepository {
  MemoryReportRepository({String? currentUserId}) {
    this.currentUserId = currentUserId ?? 'user-a';
  }

  final List<Report> _reports = [];
  StreamController<List<Report>>? _controller;

  List<Report> get items => List.unmodifiable(_reports);

  @override
  Stream<List<Report>> watchMine() {
    final controller = _controller ??= StreamController<List<Report>>.broadcast(
      onListen: () => _push(initial: true),
    );
    return controller.stream;
  }

  @override
  Future<List<Report>> listMine() async {
    final userId = requireUser();
    return _reports.where((report) => report.userId == userId).toList();
  }

  @override
  Future<Report?> findMine({
    required String targetType,
    required String targetId,
  }) async {
    final userId = requireUser();
    for (final report in _reports) {
      if (report.userId == userId &&
          report.targetType == targetType &&
          report.targetId == targetId) {
        return report;
      }
    }
    return null;
  }

  @override
  Future<Report> create({
    required String targetType,
    required String targetId,
    required String reason,
    String? description,
  }) async {
    final existing = await findMine(targetType: targetType, targetId: targetId);
    if (existing != null) return existing;

    final report = Report(
      id: 'report-${_reports.length}',
      userId: currentUserId!,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      description: description,
      status: ReportStatuses.open,
      createdAt: DateTime.now().toUtc(),
    );
    _reports.add(report);
    _push();
    return report;
  }

  void _push({bool initial = false}) {
    final controller = _controller;
    if (controller == null ||
        controller.isClosed ||
        (!initial && !controller.hasListener)) {
      return;
    }
    controller.add(List<Report>.from(_reports));
  }
}
