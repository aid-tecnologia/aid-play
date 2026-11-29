import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';

/// Repositório usado quando `Supabase.initialize` não foi chamado (builds sem
/// config e testes de widget): transforma escritas em pedido de login.
class UnavailablePlaylistRepository implements PlaylistRepository {
  const UnavailablePlaylistRepository();

  @override
  Stream<List<Playlist>> watchMine() =>
      Stream<List<Playlist>>.error(const PlaylistAuthException());

  @override
  Stream<List<PlaylistChannel>> watchChannels(String playlistId) =>
      Stream<List<PlaylistChannel>>.error(const PlaylistAuthException());

  @override
  Future<List<Playlist>> listMine() => throw const PlaylistAuthException();

  @override
  Future<Playlist> create({
    required String name,
    required PlaylistVisibility visibility,
  }) => throw const PlaylistAuthException();

  @override
  Future<Playlist> rename(String id, String name) =>
      throw const PlaylistAuthException();

  @override
  Future<Playlist> setVisibility(String id, PlaylistVisibility visibility) =>
      throw const PlaylistAuthException();

  @override
  Future<void> delete(String id) => throw const PlaylistAuthException();

  @override
  Future<void> addChannel(String playlistId, String channelId) =>
      throw const PlaylistAuthException();

  @override
  Future<void> removeChannel(String playlistId, String channelId) =>
      throw const PlaylistAuthException();

  @override
  Future<List<PlaylistChannel>> channels(String playlistId) =>
      throw const PlaylistAuthException();
}
