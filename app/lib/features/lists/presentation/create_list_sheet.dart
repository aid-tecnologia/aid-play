import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/blurred_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/playlist_providers.dart';
import '../domain/playlist_repository.dart';
import 'playlist_ui_helpers.dart';

/// Bottom sheet "Criar lista" do protótipo `aid_play_create_list`:
/// nome + segmentado Privada/Pública + botão de criação.
///
/// Abre sobre scrim escurecido e borrado, como no protótipo
/// (`surface-container-lowest/70 backdrop-blur-md`).
class CreateListSheet extends ConsumerStatefulWidget {
  const CreateListSheet({super.key, this.onCreated});

  /// Chamado com a lista recém-criada, antes do sheet ser fechado.
  final ValueChanged<Playlist>? onCreated;

  /// Atalho para abrir como bottom sheet; retorna a lista criada.
  static Future<T?> show<T>(
    BuildContext context, {
    ValueChanged<Playlist>? onCreated,
  }) {
    return showBlurredBottomSheet<T>(
      context,
      builder: (_) => CreateListSheet(onCreated: onCreated),
    );
  }

  @override
  ConsumerState<CreateListSheet> createState() => _CreateListSheetState();
}

class _CreateListSheetState extends ConsumerState<CreateListSheet> {
  late final TextEditingController _nameController;
  PlaylistVisibility _visibility = PlaylistVisibility.private;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final text = _nameController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(l10n.listName)));
      return;
    }

    setState(() => _saving = true);
    try {
      final playlist = await ref
          .read(playlistRepositoryProvider)
          .create(name: text, visibility: _visibility);
      invalidatePlaylistData(ref);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.listCreated)));
        widget.onCreated?.call(playlist);
        Navigator.of(context).pop(playlist);
      }
    } on PlaylistAuthException catch (error) {
      if (mounted) handlePlaylistError(context, error, l10n);
    } catch (error) {
      if (mounted) handlePlaylistError(context, error, l10n);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pílula de arraste do protótipo (w-12 h-1.5 outline-variant/60).
                Center(
                  child: Container(
                    width: 48,
                    height: 6,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: colors.outlineVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.playlist_add_rounded, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.createList,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: MaterialLocalizations.of(context)
                          .cancelButtonLabel,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(l10n.listName, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  enabled: !_saving,
                  maxLength: 60,
                  decoration: InputDecoration(
                    hintText: l10n.listName,
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.listVisibility, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<PlaylistVisibility>(
                  segments: [
                    ButtonSegment(
                      value: PlaylistVisibility.private,
                      label: Text(l10n.privateList),
                      icon: const Icon(Icons.lock_outline_rounded),
                    ),
                    ButtonSegment(
                      value: PlaylistVisibility.public,
                      label: Text(l10n.publicList),
                      icon: const Icon(Icons.public_rounded),
                    ),
                  ],
                  selected: {_visibility},
                  onSelectionChanged: _saving
                      ? null
                      : (selection) => setState(() {
                          _visibility = selection.isNotEmpty
                              ? selection.first
                              : PlaylistVisibility.private;
                        }),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(l10n.createList),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
