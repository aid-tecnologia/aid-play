import 'favorite_channel.dart';

/// Porta de domínio dos favoritos: a UI não conhece SQLite nem Supabase.
abstract interface class FavoriteRepository {
  /// Emite a lista completa após cada mutação local.
  Stream<List<FavoriteChannel>> watchAll();

  Future<List<FavoriteChannel>> all();

  Future<bool> isFavorite(String channelId);

  Future<void> add(FavoriteChannel favorite);

  Future<void> remove(String channelId);

  Future<void> clear();

  /// Substitui o conteúdo local — usado pela reconciliação (ADR-003).
  Future<void> replaceAll(List<FavoriteChannel> favorites);
}
