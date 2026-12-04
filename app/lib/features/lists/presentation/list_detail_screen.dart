import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/aid_app_bar.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../data/playlist_providers.dart';
import '../domain/playlist_repository.dart';
import 'playlist_ui_helpers.dart';

/// Detalhes de uma lista: canais, remoção e busca simples no catálogo.
class ListDetailScreen extends ConsumerStatefulWidget {
  const ListDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends ConsumerState<ListDetailScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _addChannel(
    BuildContext context,
    WidgetRef ref,
    String channelId,
    AppLocalizations l10n,
  ) async {
    try {
      await ref
          .read(playlistRepositoryProvider)
          .addChannel(widget.playlistId, channelId);
      invalidatePlaylistData(
        ref,
        playlistId: widget.playlistId,
        channelId: channelId,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.listUpdated)));
      }
    } on PlaylistChannelExistsException {
      // Já pertence à lista; mantém a tela estável.
    } catch (error) {
      if (context.mounted) handlePlaylistError(context, error, l10n);
    }
  }

  Future<void> _removeChannel(
    BuildContext context,
    WidgetRef ref,
    String channelId,
    AppLocalizations l10n,
  ) async {
    try {
      await ref
          .read(playlistRepositoryProvider)
          .removeChannel(widget.playlistId, channelId);
      invalidatePlaylistData(
        ref,
        playlistId: widget.playlistId,
        channelId: channelId,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.listUpdated)));
      }
    } catch (error) {
      if (context.mounted) handlePlaylistError(context, error, l10n);
    }
  }

  Widget _searchTile(
    BuildContext context,
    WidgetRef ref,
    CatalogChannel channel,
    AppLocalizations l10n,
  ) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.surfaceContainerHighest,
        child: Icon(Icons.live_tv_rounded, color: colors.primary),
      ),
      title: Text(channel.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(channel.country.toUpperCase()),
      trailing: IconButton.filled(
        // Mesmo contraste do design system: violeta com ícone branco.
        style: IconButton.styleFrom(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
        ),
        icon: const Icon(Icons.add_rounded),
        tooltip: l10n.addToList,
        onPressed: () => _addChannel(context, ref, channel.id, l10n),
      ),
    );
  }

  Widget _channelTile(
    BuildContext context,
    WidgetRef ref,
    PlaylistChannel entry,
    AppLocalizations l10n,
  ) {
    final colors = Theme.of(context).colorScheme;
    final details = ref.watch(channelDetailsProvider(entry.channelId));
    final name = details.value?.name ?? entry.channelId;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.surfaceContainerHighest,
        child: Text('${entry.position + 1}'),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(l10n.channelsInList),
      trailing: IconButton(
        icon: Icon(Icons.remove_circle_outline_rounded, color: colors.error),
        tooltip: l10n.removeFromList,
        onPressed: () => _removeChannel(context, ref, entry.channelId, l10n),
      ),
      onTap: () => context.push('/channel/${entry.channelId}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final playlists = ref.watch(playlistsStreamProvider);
    final channels = ref.watch(
      playlistChannelsStreamProvider(widget.playlistId),
    );
    final playlist = playlists.value
        ?.where((item) => item.id == widget.playlistId)
        .cast<Playlist?>()
        .firstOrNull;
    final searching = _query.trim().length >= 2;
    final results = searching
        ? ref.watch(playlistChannelSearchProvider(_query))
        : null;

    return Scaffold(
      appBar: AidAppBar(
        title: l10n.listDetails,
        showBack: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: l10n.searchHint,
            onPressed: () => _searchFocusNode.requestFocus(),
          ),
        ],
      ),
      body: SafeArea(
        child: playlists.when(
          loading: () => const LoadingState(),
          error: (error, _) => ErrorState(
            message: playlistErrorMessage(error, l10n),
            onRetry: () => ref.invalidate(playlistsStreamProvider),
          ),
          data: (_) {
            if (playlist == null) {
              return EmptyState(
                title: l10n.listEmpty,
                message: l10n.emptyMessage,
                icon: Icons.playlist_play_rounded,
              );
            }
            final isPublic = playlist.visibility == PlaylistVisibility.public;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.playlist_play_rounded, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(playlist.name, style: textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(
                              '${isPublic ? l10n.publicList : l10n.privateList}'
                              ' • ${channels.value?.length ?? 0} '
                              '${l10n.channelsInList}',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: colors.surfaceContainer,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (searching)
                  results!.when(
                    loading: () => const LoadingState(),
                    error: (error, _) =>
                        ErrorState(message: playlistErrorMessage(error, l10n)),
                    data: (items) {
                      if (items.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(48),
                          child: EmptyState(
                            title: l10n.emptyTitle,
                            message: l10n.emptyMessage,
                            icon: Icons.search_off_rounded,
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text(
                              l10n.channelsFound,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          ...items.map(
                            (channel) =>
                                _searchTile(context, ref, channel, l10n),
                          ),
                        ],
                      );
                    },
                  )
                else
                  channels.when(
                    loading: () => const LoadingState(),
                    error: (error, _) => ErrorState(
                      message: playlistErrorMessage(error, l10n),
                      onRetry: () => ref.invalidate(
                        playlistChannelsStreamProvider(widget.playlistId),
                      ),
                    ),
                    data: (entries) {
                      if (entries.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(48),
                          child: EmptyState(
                            title: l10n.listEmpty,
                            message: l10n.emptyMessage,
                            icon: Icons.playlist_play_rounded,
                          ),
                        );
                      }
                      return Column(
                        children: [
                          ...entries.map(
                            (entry) => _channelTile(context, ref, entry, l10n),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
