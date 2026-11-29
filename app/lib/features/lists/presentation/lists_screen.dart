import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_widgets.dart';
import '../data/playlist_providers.dart';
import 'create_list_sheet.dart';
import 'playlist_ui_helpers.dart';

/// Aba "Minhas listas" — cards com contagem, visibilidade e exclusão.
///
/// Registre as rotas `/lists` e `/lists/:playlistId` no GoRouter para abrir
/// esta tela e o detalhe.
class ListsScreen extends ConsumerWidget {
  const ListsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final playlists = ref.watch(playlistsStreamProvider);

    Future<void> openCreateSheet() async {
      await CreateListSheet.show(context);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myLists),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.createList,
            onPressed: openCreateSheet,
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              child: Icon(Icons.person_rounded, size: 20),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: openCreateSheet,
        tooltip: l10n.createList,
        child: const Icon(Icons.add_rounded),
      ),
      body: playlists.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: playlistErrorMessage(error, l10n),
          onRetry: () => ref.invalidate(playlistsStreamProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              title: l10n.noLists,
              message: l10n.emptyMessage,
              icon: Icons.playlist_play_rounded,
              onAction: openCreateSheet,
              actionLabel: l10n.createList,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final playlist = items[index];
              return _PlaylistCard(
                playlist: playlist,
                onOpen: () => context.push('/lists/${playlist.id}'),
                onToggleVisibility: () =>
                    _toggleVisibility(context, ref, playlist, l10n),
                onDelete: () => _confirmDelete(context, ref, playlist, l10n),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _toggleVisibility(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
    AppLocalizations l10n,
  ) async {
    final next = playlist.visibility == PlaylistVisibility.public
        ? PlaylistVisibility.private
        : PlaylistVisibility.public;
    try {
      await ref
          .read(playlistRepositoryProvider)
          .setVisibility(playlist.id, next);
      invalidatePlaylistData(ref, playlistId: playlist.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.listUpdated)));
      }
    } catch (error) {
      if (context.mounted) handlePlaylistError(context, error, l10n);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteList),
        content: Text(playlist.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteList),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(playlistRepositoryProvider).delete(playlist.id);
      invalidatePlaylistData(ref, playlistId: playlist.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.listUpdated)));
      }
    } catch (error) {
      if (context.mounted) handlePlaylistError(context, error, l10n);
    }
  }
}

class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard({
    required this.playlist,
    required this.onOpen,
    required this.onToggleVisibility,
    required this.onDelete,
  });

  final Playlist playlist;
  final VoidCallback onOpen;
  final VoidCallback onToggleVisibility;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final count = ref.watch(playlistChannelCountProvider(playlist.id));
    final isPublic = playlist.visibility == PlaylistVisibility.public;
    final visibilityLabel = isPublic ? l10n.publicList : l10n.privateList;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: colors.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Icon(
            Icons.playlist_play_rounded,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(
          playlist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Row(
          children: [
            count.when(
              data: (value) => Text('$value ${l10n.channelsInList}'),
              loading: () => Text(l10n.loading),
              error: (_, _) => Text(l10n.errorGeneric),
            ),
            const SizedBox(width: 8),
            Icon(
              isPublic ? Icons.public_rounded : Icons.lock_outline_rounded,
              size: 14,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                visibilityLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                isPublic ? Icons.lock_outline_rounded : Icons.public_rounded,
              ),
              tooltip: isPublic ? l10n.privateList : l10n.publicList,
              onPressed: onToggleVisibility,
            ),
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: colors.error),
              tooltip: l10n.deleteList,
              onPressed: onDelete,
            ),
          ],
        ),
        onTap: onOpen,
      ),
    );
  }
}
