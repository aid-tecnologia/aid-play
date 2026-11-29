import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';

/// Listas no Supabase. Toda leitura/escrita é filtrada por
/// `user_id = auth.currentUser!.id`, reforçando as policies RLS de dono.
class SupabasePlaylistRepository implements PlaylistRepository {
  SupabasePlaylistRepository({required this.client});

  final SupabaseClient client;

  static const _playlistColumns = 'id,user_id,name,visibility,created_at';
  static const _channelColumns = 'id,playlist_id,channel_id,position';

  final Map<String, StreamController<List<Playlist>>> _playlistControllers = {};
  final Map<String, StreamController<List<PlaylistChannel>>>
  _channelControllers = {};

  String _requireUserId() {
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw const PlaylistAuthException();
    return userId;
  }

  /// Confirma que a playlist existe e pertence à sessão atual.
  Future<String> _requireOwnedPlaylist(String playlistId) async {
    final userId = _requireUserId();
    final row = await client
        .from('playlists')
        .select('id')
        .eq('id', playlistId)
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) throw const PlaylistPermissionException();
    return userId;
  }

  @override
  Stream<List<Playlist>> watchMine() {
    final userId = _requireUserId();
    final controller = _playlistControllers.putIfAbsent(userId, () {
      return StreamController<List<Playlist>>.broadcast(
        onListen: () => _pushPlaylists(userId, initial: true),
      );
    });
    return controller.stream;
  }

  @override
  Stream<List<PlaylistChannel>> watchChannels(String playlistId) {
    _requireUserId();
    final controller = _channelControllers.putIfAbsent(playlistId, () {
      return StreamController<List<PlaylistChannel>>.broadcast(
        onListen: () => _pushChannels(playlistId, initial: true),
      );
    });
    return controller.stream;
  }

  @override
  Future<List<Playlist>> listMine() async {
    final userId = _requireUserId();
    final rows = await client
        .from('playlists')
        .select(_playlistColumns)
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map((row) => Playlist.fromJson(row)).toList();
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
    final userId = _requireUserId();
    final row = await client
        .from('playlists')
        .insert({
          'user_id': userId,
          'name': text,
          'visibility': visibility.wireName,
        })
        .select(_playlistColumns)
        .single();
    final playlist = Playlist.fromJson(row);
    _pushPlaylists(userId);
    return playlist;
  }

  @override
  Future<Playlist> rename(String id, String name) async {
    final text = name.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Nome da lista vazio');
    }
    final userId = await _requireOwnedPlaylist(id);
    final row = await client
        .from('playlists')
        .update({'name': text})
        .eq('id', id)
        .eq('user_id', userId)
        .select(_playlistColumns)
        .maybeSingle();
    if (row == null) throw const PlaylistPermissionException();
    final playlist = Playlist.fromJson(row);
    _pushPlaylists(userId);
    return playlist;
  }

  @override
  Future<Playlist> setVisibility(
    String id,
    PlaylistVisibility visibility,
  ) async {
    final userId = await _requireOwnedPlaylist(id);
    final row = await client
        .from('playlists')
        .update({'visibility': visibility.wireName})
        .eq('id', id)
        .eq('user_id', userId)
        .select(_playlistColumns)
        .maybeSingle();
    if (row == null) throw const PlaylistPermissionException();
    final playlist = Playlist.fromJson(row);
    _pushPlaylists(userId);
    return playlist;
  }

  @override
  Future<void> delete(String id) async {
    final userId = await _requireOwnedPlaylist(id);
    await client.from('playlists').delete().eq('id', id).eq('user_id', userId);
    _pushPlaylists(userId);
    _pushChannels(id);
  }

  @override
  Future<void> addChannel(String playlistId, String channelId) async {
    final userId = await _requireOwnedPlaylist(playlistId);
    final existing = await client
        .from('playlist_channels')
        .select('id')
        .eq('playlist_id', playlistId)
        .eq('channel_id', channelId)
        .maybeSingle();
    if (existing != null) throw const PlaylistChannelExistsException();

    final last = await client
        .from('playlist_channels')
        .select('position')
        .eq('playlist_id', playlistId)
        .order('position', ascending: false)
        .limit(1);
    final position = last.isEmpty
        ? 0
        : (last.first['position'] as num).toInt() + 1;
    await client.from('playlist_channels').insert({
      'playlist_id': playlistId,
      'channel_id': channelId,
      'position': position,
    });
    _pushChannels(playlistId);
    _pushPlaylists(userId);
  }

  @override
  Future<void> removeChannel(String playlistId, String channelId) async {
    final userId = await _requireOwnedPlaylist(playlistId);
    await client
        .from('playlist_channels')
        .delete()
        .eq('playlist_id', playlistId)
        .eq('channel_id', channelId);
    _pushChannels(playlistId);
    _pushPlaylists(userId);
  }

  @override
  Future<List<PlaylistChannel>> channels(String playlistId) async {
    await _requireOwnedPlaylist(playlistId);
    final rows = await client
        .from('playlist_channels')
        .select(_channelColumns)
        .eq('playlist_id', playlistId)
        .order('position');
    return rows.map((row) => PlaylistChannel.fromJson(row)).toList();
  }

  void _pushPlaylists(String userId, {bool initial = false}) {
    final controller = _playlistControllers[userId];
    if (controller == null) return;
    _push(controller, listMine, initial: initial);
  }

  void _pushChannels(String playlistId, {bool initial = false}) {
    final controller = _channelControllers[playlistId];
    if (controller == null) return;
    _push(controller, () => channels(playlistId), initial: initial);
  }

  void _push<T>(
    StreamController<T> controller,
    Future<T> Function() load, {
    bool initial = false,
  }) {
    if (controller.isClosed || (!initial && !controller.hasListener)) return;
    unawaited(() async {
      try {
        if (!controller.isClosed) controller.add(await load());
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }());
  }

  /// Fecha os controladores quando o provider é descartado.
  Future<void> dispose() async {
    for (final controller in _playlistControllers.values) {
      if (!controller.isClosed) await controller.close();
    }
    for (final controller in _channelControllers.values) {
      if (!controller.isClosed) await controller.close();
    }
    _playlistControllers.clear();
    _channelControllers.clear();
  }
}
