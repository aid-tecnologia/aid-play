import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/aid_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_widgets.dart';
import '../../favorites/data/favorites_providers.dart';
import '../../favorites/domain/favorite_channel.dart';
import '../data/history_providers.dart';
import '../domain/history_entry.dart';

/// Histórico local com "continuar assistindo" (spec aid_play_history).
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int _filter = 0;

  String _relativeTime(DateTime watchedAt, AppLocalizations l10n) {
    final minutes = DateTime.now().difference(watchedAt).inMinutes;
    if (minutes < 1) return l10n.today;
    if (minutes < 60) return l10n.minutesAgo(minutes);
    if (minutes < 1440) return l10n.hoursAgo(minutes ~/ 60);
    return l10n.earlier;
  }

  Future<void> _showEntryOptions(HistoryEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.favorite_border_rounded),
              title: Text(l10n.addToFavorites),
              onTap: () => Navigator.of(context).pop('favorite'),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(l10n.viewEpgGuide),
              onTap: () => Navigator.of(context).pop('epg'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(l10n.removeFromHistory),
              onTap: () => Navigator.of(context).pop('remove'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'favorite':
        final repository = await ref.read(favoriteRepositoryProvider.future);
        await repository.add(
          FavoriteChannel(
            id: entry.channelId,
            name: entry.name,
            logo: entry.logo,
            createdAt: DateTime.now().toUtc(),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.favoriteAdded)));
        }
      case 'epg':
        context.push('/channel/${entry.channelId}');
      case 'remove':
        final repository = await ref.read(historyRepositoryProvider.future);
        final all = await repository.all();
        await repository.replaceAll(
          all.where((item) => item.id != entry.id).toList(),
        );
    }
  }

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clear),
        content: Text(l10n.historyCleared),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final repository = await ref.read(historyRepositoryProvider.future);
    await repository.clear();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.historyCleared)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final history = ref.watch(historyStreamProvider);
    final last = ref.watch(lastWatchedProvider);

    return Scaffold(
      appBar: AidAppBar(title: l10n.history, showLogo: true, showAvatar: true),
      body: history.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(message: l10n.errorGeneric),
        data: (items) {
          final filtered = _filter == 0 ? items : _filterItems(items, _filter);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.watchHistory,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.historySubtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: items.isEmpty ? null : _clear,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(l10n.clear),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            [
                              l10n.allHistory,
                              l10n.today,
                              l10n.thisWeek,
                              l10n.earlier,
                            ][i],
                          ),
                          selected: _filter == i,
                          onSelected: (_) => setState(() => _filter = i),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (items.isNotEmpty)
                last.when(
                  data: (entry) => entry == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ContinueWatching(entry: entry),
                        ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(48),
                  child: EmptyState(
                    title: l10n.noHistory,
                    message: l10n.emptyMessage,
                    icon: Icons.history_toggle_off_rounded,
                    onAction: () => context.push('/explore'),
                    actionLabel: l10n.exploreLiveTv,
                  ),
                )
              else
                ..._buildGroups(filtered, l10n),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _CloudSyncCard(l10n: l10n),
              ),
            ],
          );
        },
      ),
    );
  }

  List<HistoryEntry> _filterItems(List<HistoryEntry> items, int filter) {
    final now = DateTime.now();
    return items.where((entry) {
      final difference = now.difference(entry.watchedAt).inDays;
      return switch (filter) {
        1 => difference == 0,
        2 => difference <= 7,
        _ => difference > 7,
      };
    }).toList();
  }

  List<Widget> _buildGroups(List<HistoryEntry> items, AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final groups = <int, List<HistoryEntry>>{};
    for (final entry in items) {
      final days = now.difference(entry.watchedAt).inDays;
      final key = days <= 0
          ? 0
          : days <= 7
          ? 1
          : 2;
      groups.putIfAbsent(key, () => []).add(entry);
    }
    final labels = [l10n.today, l10n.thisWeek, l10n.earlier];
    final widgets = <Widget>[];
    for (final key in groups.keys.toList()..sort()) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF44DDBC),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${labels[key]} • ${groups[key]!.length} ${l10n.channelsFound}',
              ),
            ],
          ),
        ),
      );
      for (final entry in groups[key]!) {
        widgets.add(
          ListTile(
            leading: entry.logo.isEmpty
                ? const Icon(Icons.live_tv_rounded)
                : Image.network(
                    entry.logo,
                    width: 56,
                    height: 56,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.live_tv_rounded),
                  ),
            title: Text(entry.name),
            subtitle: Text(
              '${l10n.watchedLabel} ${_relativeTime(entry.watchedAt, l10n)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filled(
                  // Spec: bg-primary-container + on-primary-container. Sem o
                  // estilo explícito, o IconTheme do ListTile sobrescreve a
                  // cor do ícone (fica claro sobre claro).
                  style: IconButton.styleFrom(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: () => context.push('/channel/${entry.channelId}'),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded),
                  onPressed: () => _showEntryOptions(entry),
                ),
              ],
            ),
            onTap: () => context.push('/channel/${entry.channelId}'),
          ),
        );
      }
    }
    return widgets;
  }
}

class _ContinueWatching extends StatelessWidget {
  const _ContinueWatching({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.continueWatching,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => context.push('/channel/${entry.channelId}'),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.live_tv_rounded, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        l10n.watchedLabel,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: 0.65,
                        color: colors.primaryContainer,
                        backgroundColor: colors.surfaceContainerHighest,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CloudSyncCard extends StatelessWidget {
  const _CloudSyncCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_sync_rounded, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cloudSync,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.cloudSyncBody,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
