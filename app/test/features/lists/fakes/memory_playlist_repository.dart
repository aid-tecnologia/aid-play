import 'dart:async';

import 'package:aid_play/features/lists/domain/playlist.dart';
import 'package:aid_play/features/lists/domain/playlist_repository.dart';

/// Repositório em memória com as mesmas regras do Supabase (RLS de dono e
/// `UNIQUE (playlist_id, channel_id)`), usado nos testes da Fase 6.
class MemoryPlaylistRepository implements PlaylistRepository {
  MemoryPlaylistRepository({this._currentUserId = 'user-a'});

  String? _currentUserId;
  int _nextId = 1;

  final List<Playlist> _playlists = <Playlist>[];
  final List<PlaylistChannel> _channels = <PlaylistChannel>[];
  StreamController<List<Playlist>>? _playlistController;
  final Map<String, StreamController<List<PlaylistChannel>>>
  _channelControllers = {};

  List<Playlist> get items => List.unmodifiable(_playlists);

  List<PlaylistChannel> channelsOf(String playlistId) {
    final entries =
        _channels.where((entry) => entry.playlistId == playlistId).toList()
          ..sort((a, b) => a.position.compareTo(b.position));
    return List.unmodifiable(entries);
  }

  /// Troca a sessão; `null` reproduz navegação anônima.
  void signIn(String? userId) => _currentUserId = userId;

  /// Insere diretamente para preparar cenários de teste.
  void seed(Playlist playlist) => _playlists.add(playlist);

  String _requireUser() {
    final userId = _currentUserId;
    if (userId == null) throw const PlaylistAuthException();
    return userId;
  }

  Playlist _requireOwned(String playlistId) {
    final userId = _requireUser();
    final playlist = _playlists
        .where((item) => item.id == playlistId)
        .firstOrNull;
    if (playlist == null || playlist.userId != userId) {
      throw const PlaylistPermissionException();
    }
    return playlist;
  }

  @override
  Stream<List<Playlist>> watchMine() {
    _requireUser();
    final controller = _playlistController ??=
        StreamController<List<Playlist>>.broadcast(
          onListen: () => _pushPlaylists(initial: true),
        );
    return controller.stream;
  }

  @override
  Stream<List<PlaylistChannel>> watchChannels(String playlistId) {
    _requireUser();
    final controller = _channelControllers.putIfAbsent(playlistId, () {
      return StreamController<List<PlaylistChannel>>.broadcast(
        onListen: () => _pushChannels(playlistId, initial: true),
      );
    });
    return controller.stream;
  }

  @override
  Future<List<Playlist>> listMine() async {
    final userId = _requireUser();
    return _playlists.where((item) => item.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Playlist> create({
    required String name,
    required PlaylistVisibility visibility,
  }) async {
    final text = name.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Nome da lista vazio');
    }
    final userId = _requireUser();
    final playlist = Playlist(
      id: 'playlist-${_nextId++}',
      userId: userId,
      name: text,
      visibility: visibility,
      createdAt: DateTime.utc(2026, 11, 29, 12, _nextId),
    );
    _playlists.add(playlist);
    _pushPlaylists();
    return playlist;
  }

  @override
  Future<Playlist> rename(String id, String name) async {
    final playlist = _requireOwned(id);
    final text = name.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Nome da lista vazio');
    }
    final renamed = playlist.copyWith(name: text);
    _playlists[_playlists.indexOf(playlist)] = renamed;
    _pushPlaylists();
    return renamed;
  }

  @override
  Future<Playlist> setVisibility(
    String id,
    PlaylistVisibility visibility,
  ) async {
    final playlist = _requireOwned(id);
    final updated = playlist.copyWith(visibility: visibility);
    _playlists[_playlists.indexOf(playlist)] = updated;
    _pushPlaylists();
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    _requireOwned(id);
    _playlists.removeWhere((item) => item.id == id);
    _channels.removeWhere((entry) => entry.playlistId == id);
    _pushPlaylists();
    _pushChannels(id);
  }

  @override
  Future<void> addChannel(String playlistId, String channelId) async {
    _requireOwned(playlistId);
    final duplicate = _channels.any(
      (entry) => entry.playlistId == playlistId && entry.channelId == channelId,
    );
    if (duplicate) throw const PlaylistChannelExistsException();
    _channels.add(
      PlaylistChannel(
        playlistId: playlistId,
        channelId: channelId,
        position: channelsOf(playlistId).length,
      ),
    );
    _pushChannels(playlistId);
    _pushPlaylists();
  }

  @override
  Future<void> removeChannel(String playlistId, String channelId) async {
    _requireOwned(playlistId);
    _channels.removeWhere(
      (entry) => entry.playlistId == playlistId && entry.channelId == channelId,
    );
    _pushChannels(playlistId);
    _pushPlaylists();
  }

  @override
  Future<List<PlaylistChannel>> channels(String playlistId) async {
    _requireOwned(playlistId);
    return channelsOf(playlistId);
  }

  void _pushPlaylists({bool initial = false}) {
    final controller = _playlistController;
    if (controller == null || controller.isClosed) return;
    if (initial || controller.hasListener) {
      controller.add(List.unmodifiable(_playlists));
    }
  }

  void _pushChannels(String playlistId, {bool initial = false}) {
    final controller = _channelControllers[playlistId];
    if (controller == null || controller.isClosed) return;
    if (initial || controller.hasListener) {
      controller.add(channelsOf(playlistId));
    }
  }
}
