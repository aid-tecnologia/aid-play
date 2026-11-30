import 'package:aid_play/features/ratings/data/community_unavailable_repositories.dart';
import 'package:aid_play/features/ratings/data/rating_providers.dart';
import 'package:aid_play/features/reports/data/report_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/comment.dart';
import '../domain/comment_repository.dart';
import 'comment_repository_impl.dart';

/// Repositório de comentários — substituível em testes com `overrides`.
final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const UnavailableCommentRepository();
  final repository = SupabaseCommentRepository(
    client: client,
    reports: ref.watch(reportRepositoryProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// Comentários visíveis do canal, com o estado inicial incluído.
final commentsStreamProvider = StreamProvider.family<List<Comment>, String>((
  ref,
  channelId,
) {
  return ref.watch(commentRepositoryProvider).watchByChannel(channelId);
});

/// Comentários visíveis do usuário autenticado (usado no perfil).
final myCommentsProvider = FutureProvider<List<Comment>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const <Comment>[];
  return ref.watch(commentRepositoryProvider).listMine(userId);
});
