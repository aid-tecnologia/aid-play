import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';
import 'supabase_playlist_repository.dart';
import 'unavailable_playlist_repository.dart';

/// Reexportação conveniente para as telas que consomem apenas os providers.
export '../domain/playlist.dart'
    show Playlist, PlaylistChannel, PlaylistVisibility;

/// `null` quando `Supabase.initialize` não foi chamado (testes de widget).
final playlistSupabaseClientProvider = Provider<SupabaseClient?>((ref) {
  try {
    return Supabase.instance.client;
  } on AssertionError {
    return null;
  }
});

/// Usuário autenticado, usado pelas telas para decidir o pedido de login.
final playlistCurrentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.id;
});

/// Repositório de listas — substituível em testes com `overrides`.
final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  final client = ref.watch(playlistSupabaseClientProvider);
  if (client == null) return const UnavailablePlaylistRepository();
  final repository = SupabasePlaylistRepository(client: client);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Listas do usuário (stream principal das telas).
final playlistsStreamProvider = StreamProvider<List<Playlist>>((ref) {
  return ref.watch(playlistRepositoryProvider).watchMine();
});

/// Canais de uma lista, atualizados após inclusões/remoções.
final playlistChannelsStreamProvider =
    StreamProvider.family<List<PlaylistChannel>, String>((ref, playlistId) {
      return ref.watch(playlistRepositoryProvider).watchChannels(playlistId);
    });

/// Contagem de canais exibida nos cards de "Minhas listas".
final playlistChannelCountProvider = FutureProvider.family<int, String>((
  ref,
  playlistId,
) async {
  // Recalcula quando qualquer lista é criada, renomeada ou excluída.
  ref.watch(playlistsStreamProvider);
  final channels = await ref
      .watch(playlistRepositoryProvider)
      .channels(playlistId);
  return channels.length;
});

/// IDs das listas do usuário que já contêm determinado canal.
final playlistMembershipProvider = FutureProvider.family<Set<String>, String>((
  ref,
  channelId,
) async {
  ref.watch(playlistsStreamProvider);
  final repository = ref.watch(playlistRepositoryProvider);
  final playlists = await repository.listMine();
  final membership = <String>{};
  for (final playlist in playlists) {
    final channels = await repository.channels(playlist.id);
    if (channels.any((entry) => entry.channelId == channelId)) {
      membership.add(playlist.id);
    }
  }
  return membership;
});

/// Busca simples de canais do catálogo para adicionar a uma lista.
final playlistChannelSearchProvider =
    FutureProvider.family<List<CatalogChannel>, String>((ref, query) async {
      final text = query.trim();
      if (text.isEmpty) return const <CatalogChannel>[];
      final repository = await ref.watch(catalogRepositoryProvider.future);
      final page = await repository.query(CatalogQuery(search: text, limit: 8));
      return page.items;
    });
