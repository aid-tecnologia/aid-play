import 'playlist.dart';

/// Sem sessão ativa: a UI traduz [messageKey] para
/// `AppLocalizations.loginRequired`.
class PlaylistAuthException implements Exception {
  const PlaylistAuthException([this.messageKey = 'loginRequired']);

  final String messageKey;

  @override
  String toString() => 'PlaylistAuthException: $messageKey';
}

/// A playlist existe, mas não pertence ao usuário autenticado (RLS).
class PlaylistPermissionException implements Exception {
  const PlaylistPermissionException([this.messageKey = 'errorGeneric']);

  final String messageKey;

  @override
  String toString() => 'PlaylistPermissionException: $messageKey';
}

/// Violação de `UNIQUE (playlist_id, channel_id)`.
class PlaylistChannelExistsException implements Exception {
  const PlaylistChannelExistsException([this.messageKey = 'errorGeneric']);

  final String messageKey;

  @override
  String toString() => 'PlaylistChannelExistsException: $messageKey';
}

/// Porta de domínio das listas personalizadas: a UI não conhece Supabase/RLS.
abstract interface class PlaylistRepository {
  /// Listas do usuário autenticado, com o estado inicial incluído.
  Stream<List<Playlist>> watchMine();

  /// Leitura única das listas do usuário autenticado.
  Future<List<Playlist>> listMine();

  /// Cria uma lista para o usuário autenticado.
  Future<Playlist> create({
    required String name,
    required PlaylistVisibility visibility,
  });

  /// Renomeia uma lista própria.
  Future<Playlist> rename(String id, String name);

  /// Alterna `private`/`public` de uma lista própria.
  Future<Playlist> setVisibility(String id, PlaylistVisibility visibility);

  /// Exclui uma lista própria (os canais cascateiam no banco).
  Future<void> delete(String id);

  /// Adiciona um canal; lança [PlaylistChannelExistsException] se já existir.
  Future<void> addChannel(String playlistId, String channelId);

  /// Remove um canal da lista própria.
  Future<void> removeChannel(String playlistId, String channelId);

  /// Canais de uma lista própria, ordenados por `position`.
  Future<List<PlaylistChannel>> channels(String playlistId);

  /// Versão reativa de [channels] para a tela de detalhes.
  Stream<List<PlaylistChannel>> watchChannels(String playlistId);
}
