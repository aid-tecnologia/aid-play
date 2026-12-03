import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/community_exceptions.dart';
import '../domain/rating.dart';
import '../domain/rating_repository.dart';
import 'community_supabase_helpers.dart';

/// Avaliações no Supabase: `UNIQUE (user_id, channel_id)` garante uma nota por
/// usuário/canal; `upsert` com `on_conflict` atualiza a nota existente.
class SupabaseRatingRepository implements RatingRepository {
  SupabaseRatingRepository({required this.client});

  final SupabaseClient client;

  static const _columns = 'id,user_id,channel_id,score,created_at,updated_at';

  /// Um controlador por canal evita que telas diferentes compartilhem streams.
  final Map<String, StreamController<List<Rating>>> _controllers = {};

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
    // ADR-007: notas são públicas; RLS/GRANT permitem leitura anônima.
    final rows = await client
        .from('ratings')
        .select(_columns)
        .eq('channel_id', channelId)
        .order('created_at', ascending: false);
    final names = await fetchAuthorNames(
      client,
      rows.map((row) => row['user_id'] as String),
    );
    return rows
        .map(
          (row) => Rating.fromJson(
            row,
            authorName: names[row['user_id'] as String] ?? '',
          ),
        )
        .toList();
  }

  @override
  Future<List<Rating>> listMine(String userId) async {
    final rows = await client
        .from('ratings')
        .select(_columns)
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    final names = await fetchAuthorNames(
      client,
      rows.map((row) => row['user_id'] as String),
    );
    return rows
        .map(
          (row) => Rating.fromJson(
            row,
            authorName: names[row['user_id'] as String] ?? '',
          ),
        )
        .toList();
  }

  @override
  Future<RatingSummary> summary(String channelId) async {
    return RatingSummary.fromRatings(await listByChannel(channelId));
  }

  @override
  Future<Map<String, RatingSummary>> allSummaries() async {
    final rows = await client
        .from('ratings')
        .select('channel_id,score')
        .order('created_at', ascending: false);
    final grouped = <String, List<Rating>>{};
    for (final row in rows) {
      final channelId = row['channel_id'] as String;
      final score = row['score'] as int;
      grouped
          .putIfAbsent(channelId, () => <Rating>[])
          .add(
            Rating(
              id: '',
              userId: '',
              channelId: channelId,
              score: score,
              createdAt: DateTime.utc(1970),
              updatedAt: DateTime.utc(1970),
            ),
          );
    }
    return {
      for (final entry in grouped.entries)
        entry.key: RatingSummary.fromRatings(entry.value),
    };
  }

  @override
  Future<Rating> upsert({required String channelId, required int score}) async {
    if (score < 1 || score > 5) {
      throw ArgumentError.value(
        score,
        'score',
        'A nota deve estar entre 1 e 5',
      );
    }
    final userId = requireCommunityUserId(client);
    final row = await client
        .from('ratings')
        .upsert({
          'user_id': userId,
          'channel_id': channelId,
          'score': score,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,channel_id')
        .select(_columns)
        .single();
    final names = await fetchAuthorNames(client, {userId});
    final rating = Rating.fromJson(row, authorName: names[userId] ?? '');
    _push(channelId);
    return rating;
  }

  @override
  Future<void> delete(String ratingId) async {
    final userId = requireCommunityUserId(client);
    final existing = await client
        .from('ratings')
        .select('channel_id')
        .eq('id', ratingId)
        .eq('user_id', userId)
        .maybeSingle();
    if (existing == null) throw const CommunityPermissionException();

    await client
        .from('ratings')
        .delete()
        .eq('id', ratingId)
        .eq('user_id', userId);
    _push(existing['channel_id'] as String);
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
