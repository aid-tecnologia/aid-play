import 'rating.dart';

/// Porta de domínio das avaliações — a UI não conhece Supabase nem RLS.
abstract interface class RatingRepository {
  /// Lista reativa das avaliações de um canal, com o estado inicial incluído.
  Stream<List<Rating>> watchByChannel(String channelId);

  /// Uma avaliação por usuário/canal; a média e a contagem vêm de [summary].
  Future<List<Rating>> listByChannel(String channelId);

  /// Avaliações feitas por um usuário, em qualquer canal (para o perfil).
  Future<List<Rating>> listMine(String userId);

  /// Média, contagem e distribuição de 1 a 5 estrelas do canal.
  Future<RatingSummary> summary(String channelId);

  /// Resumos de todos os canais em uma única consulta (evita N+1 nas listas).
  Future<Map<String, RatingSummary>> allSummaries();

  /// Cria ou atualiza a avaliação do usuário autenticado no canal.
  ///
  /// Lança [ArgumentError] fora do intervalo 1..5 e [CommunityAuthException]
  /// quando não há usuário autenticado (importar `community_exceptions.dart`).
  Future<Rating> upsert({required String channelId, required int score});

  /// Remove apenas a avaliação do próprio usuário.
  Future<void> delete(String ratingId);
}
