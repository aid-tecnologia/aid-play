import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_widgets.dart';
import '../data/playlist_providers.dart';
import '../domain/playlist_repository.dart';
import 'create_list_sheet.dart';
import 'playlist_ui_helpers.dart';

/// Bottom sheet reutilizável: adiciona/remove um canal das listas do usuário.
class AddToListSheet extends ConsumerWidget {
  const AddToListSheet({super.key, required this.channelId});

  final String channelId;

  /// Abre o sheet para o [channelId] canônico do catálogo.
  static Future<T?> show<T>(BuildContext context, {required String channelId}) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddToListSheet(channelId: channelId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final playlists = ref.watch(playlistsStreamProvider);
    final membership = ref.watch(playlistMembershipProvider(channelId));

    Future<void> toggle(String playlistId) async {
      final isMember = membership.value?.contains(playlistId) ?? false;
      try {
        final repository = ref.read(playlistRepositoryProvider);
        if (isMember) {
          await repository.removeChannel(playlistId, channelId);
        } else {
          await repository.addChannel(playlistId, channelId);
        }
        invalidatePlaylistData(
          ref,
          playlistId: playlistId,
          channelId: channelId,
        );
      } on PlaylistChannelExistsException {
        // Já estava na lista: nada a fazer.
      } catch (error) {
        if (context.mounted) handlePlaylistError(context, error, l10n);
      }
    }

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.playlist_add_check_rounded, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.addToList,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: playlists.when(
                loading: () => const LoadingState(),
                error: (error, _) =>
                    ErrorState(message: playlistErrorMessage(error, l10n)),
                data: (items) {
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: EmptyState(
                        title: l10n.noLists,
                        message: l10n.emptyMessage,
                        icon: Icons.playlist_play_rounded,
                      ),
                    );
                  }
                  return Material(
                    color: Colors.transparent,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final playlist = items[index];
                        final count = ref.watch(
                          playlistChannelCountProvider(playlist.id),
                        );
                        final selected =
                            membership.value?.contains(playlist.id) ?? false;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colors.surfaceContainerHighest,
                            child: Icon(
                              Icons.playlist_play_rounded,
                              color: colors.primary,
                            ),
                          ),
                          title: Text(
                            playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: count.when(
                            data: (value) =>
                                Text('$value ${l10n.channelsInList}'),
                            loading: () => Text(l10n.loading),
                            error: (_, _) => Text(l10n.errorGeneric),
                          ),
                          trailing: Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: selected ? colors.primary : colors.outline,
                          ),
                          onTap: () => toggle(playlist.id),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).maybePop();
                CreateListSheet.show(context);
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.createList),
            ),
          ],
        ),
      ),
    );
  }
}
