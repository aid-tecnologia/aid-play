import 'dart:async';

import 'package:aid_play/features/ratings/data/community_supabase_helpers.dart';
import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:aid_play/features/reports/domain/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/comment.dart';
import '../domain/comment_repository.dart';

/// Comentários no Supabase: leitura pública de `status = visible` e escrita
/// restrita ao autor pelas policies RLS (reforçadas aqui com `eq('user_id')`).
class SupabaseCommentRepository implements CommentRepository {
  SupabaseCommentRepository({required this.client, required this.reports});

  final SupabaseClient client;
  final ReportRepository reports;

  static const _columns =
      'id,user_id,channel_id,content,status,created_at,updated_at';

  final Map<String, StreamController<List<Comment>>> _controllers = {};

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
    final rows = await client
        .from('comments')
        .select(_columns)
        .eq('channel_id', channelId)
        .eq('status', CommentStatus.visible.wireName)
        .order('created_at', ascending: false);
    final names = await fetchAuthorNames(
      client,
      rows.map((row) => row['user_id'] as String),
    );
    return rows
        .map(
          (row) => Comment.fromJson(
            row,
            authorName: names[row['user_id'] as String] ?? '',
          ),
        )
        .toList();
  }

  @override
  Future<List<Comment>> listMine(String userId) async {
    final rows = await client
        .from('comments')
        .select(_columns)
        .eq('user_id', userId)
        .eq('status', CommentStatus.visible.wireName)
        .order('created_at', ascending: false);
    final names = await fetchAuthorNames(
      client,
      rows.map((row) => row['user_id'] as String),
    );
    return rows
        .map(
          (row) => Comment.fromJson(
            row,
            authorName: names[row['user_id'] as String] ?? '',
          ),
        )
        .toList();
  }

  @override
  Future<Comment> create({
    required String channelId,
    required String content,
  }) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(content, 'content', 'Comentário vazio');
    }
    final userId = requireCommunityUserId(client);
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await client
        .from('comments')
        .insert({
          'user_id': userId,
          'channel_id': channelId,
          'content': text,
          'status': CommentStatus.visible.wireName,
          'created_at': now,
          'updated_at': now,
        })
        .select(_columns)
        .single();
    final names = await fetchAuthorNames(client, {userId});
    final comment = Comment.fromJson(row, authorName: names[userId] ?? '');
    _push(channelId);
    return comment;
  }

  @override
  Future<Comment> update({required String id, required String content}) async {
    final text = content.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(content, 'content', 'Comentário vazio');
    }
    final userId = requireCommunityUserId(client);
    final row = await client
        .from('comments')
        .update({
          'content': text,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .eq('user_id', userId)
        .select(_columns)
        .maybeSingle();
    if (row == null) throw const CommunityPermissionException();

    final names = await fetchAuthorNames(client, {userId});
    final comment = Comment.fromJson(row, authorName: names[userId] ?? '');
    _push(comment.channelId);
    return comment;
  }

  @override
  Future<void> delete(String id) async {
    final userId = requireCommunityUserId(client);
    final existing = await client
        .from('comments')
        .select('channel_id')
        .eq('id', id)
        .eq('user_id', userId)
        .maybeSingle();
    if (existing == null) throw const CommunityPermissionException();

    await client.from('comments').delete().eq('id', id).eq('user_id', userId);
    _push(existing['channel_id'] as String);
  }

  @override
  Future<void> report({
    required String commentId,
    required String reason,
    String? description,
  }) async {
    await reports.create(
      targetType: ReportTargetTypes.comment,
      targetId: commentId,
      reason: reason,
      description: description,
    );
  }

  void _push(String channelId, {bool initial = false}) {
    final controller = _controllers[channelId];
    if (controller == null) return;
    pushToListeners(
      controller,
      () => listByChannel(channelId),
      requireListener: !initial,
    );
  }

  /// Fecha os controladores quando o provider é descartado.
  Future<void> dispose() async {
    for (final controller in _controllers.values) {
      if (!controller.isClosed) await controller.close();
    }
    _controllers.clear();
  }
}
