import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/rating.dart';
import '../domain/rating_repository.dart';
import 'community_unavailable_repositories.dart';
import 'rating_repository_impl.dart';

/// Reexportação conveniente para as telas que consomem apenas os providers.
export '../domain/rating.dart' show Rating, RatingSummary;

/// Cliente Supabase compartilhado pelas três features da comunidade.
///
/// `null` quando `Supabase.initialize` não foi chamado (builds sem config e
/// testes de widget): os repositórios caem para versões somente leitura.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  try {
    return Supabase.instance.client;
  } on AssertionError {
    return null;
  }
});

/// Usuário autenticado (nulo para navegação anônima).
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.id;
});

/// Repositório de avaliações — substituível em testes com `overrides`.
final ratingRepositoryProvider = Provider<RatingRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const UnavailableRatingRepository();
  final repository = SupabaseRatingRepository(client: client);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Stream reativa das avaliações de um canal.
final ratingsStreamProvider = StreamProvider.family<List<Rating>, String>((
  ref,
  channelId,
) {
  return ref.watch(ratingRepositoryProvider).watchByChannel(channelId);
});

/// Média, contagem e distribuição derivadas da própria stream (sem extra RPC).
final ratingSummaryProvider = Provider.family<RatingSummary, String>((
  ref,
  channelId,
) {
  final ratings =
      ref.watch(ratingsStreamProvider(channelId)).value ?? const <Rating>[];
  return RatingSummary.fromRatings(ratings);
});

/// Resumos de todos os canais em uma única consulta (usado nos cards).
final allRatingSummariesProvider = FutureProvider<Map<String, RatingSummary>>((
  ref,
) async {
  return ref.watch(ratingRepositoryProvider).allSummaries();
});

/// Avaliações do usuário autenticado em qualquer canal (usado no perfil).
final myRatingsProvider = FutureProvider<List<Rating>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const <Rating>[];
  return ref.watch(ratingRepositoryProvider).listMine(userId);
});
