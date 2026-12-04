import 'dart:async';

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/aid_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/application/discovery_providers.dart';
import '../../ratings/data/rating_providers.dart';

/// Busca e descoberta com filtros de categoria, país e idioma.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  Timer? _debounce;
  int _sort = 0; // 0 populares, 1 A-Z, 2 mais bem avaliados

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        ref.read(catalogQueryProvider.notifier).setSearch(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = ref.watch(catalogQueryProvider);
    final facets = ref.watch(catalogFacetsProvider);
    final page = ref.watch(catalogPageProvider(query));
    final popular = ref.watch(popularChannelIdsProvider);
    final topRated = ref.watch(topRatedChannelIdsProvider);
    final summaries = ref.watch(allRatingSummariesProvider);
    List<String> ranked(String kind) =>
        switch (kind == 'top' ? topRated : popular) {
          AsyncData(:final value) => value,
          _ => const <String>[],
        };

    return Scaffold(
      appBar: AidAppBar(
        title: l10n.explore,
        showLogo: true,
        showSearch: true,
        showAvatar: true,
        onSearch: () => _searchFocusNode.requestFocus(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: l10n.microphoneHint,
                  icon: const Icon(Icons.mic_none_rounded),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.microphoneHint)),
                    );
                  },
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: page.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: l10n.errorGeneric,
                onRetry: () => ref.invalidate(catalogManifestProvider),
              ),
              data: (result) => CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: facets.when(
                      data: (data) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FilterRow(
                            label: l10n.filterByCategory,
                            values: data.categories.keys.take(5).toList(),
                            selected: query.category,
                            onSelected: (value) => ref
                                .read(catalogQueryProvider.notifier)
                                .setCategory(value),
                          ),
                          _FilterRow(
                            label: l10n.filterByCountry,
                            values: data.countries.keys.take(5).toList(),
                            selected: query.country,
                            onSelected: (value) => ref
                                .read(catalogQueryProvider.notifier)
                                .setCountry(value),
                          ),
                          _FilterRow(
                            label: l10n.filterByLanguage,
                            values: data.languages.keys.take(5).toList(),
                            selected: query.language,
                            onSelected: (value) => ref
                                .read(catalogQueryProvider.notifier)
                                .setLanguage(value),
                          ),
                        ],
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${result.total} ${l10n.channelsFound.toLowerCase()}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          DropdownButton<int>(
                            value: _sort,
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            items: [
                              DropdownMenuItem(
                                value: 0,
                                child: Text(l10n.sortMostPopular),
                              ),
                              DropdownMenuItem(
                                value: 1,
                                child: Text(l10n.sortAZ),
                              ),
                              DropdownMenuItem(
                                value: 2,
                                child: Text(l10n.topRatedChannels),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _sort = value ?? 0),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (result.items.isEmpty)
                    SliverFillRemaining(
                      child: EmptyState(
                        title: l10n.emptyTitle,
                        message: l10n.emptyMessage,
                        icon: Icons.search_off_rounded,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.95,
                            ),
                        delegate: SliverChildBuilderDelegate((_, index) {
                          final items = [...result.items];
                          if (_sort == 1) {
                            items.sort(
                              (a, b) => a.name.toLowerCase().compareTo(
                                b.name.toLowerCase(),
                              ),
                            );
                          } else {
                            final order = <String, int>{};
                            for (final id in ranked(
                              _sort == 2 ? 'top' : 'popular',
                            )) {
                              order.putIfAbsent(id, () => order.length);
                            }
                            if (order.isNotEmpty) {
                              items.sort((a, b) {
                                final ai = order[a.id] ?? order.length;
                                final bi = order[b.id] ?? order.length;
                                return ai.compareTo(bi);
                              });
                            }
                          }
                          final channel = items[index];
                          return ChannelCard(
                            channel: channel,
                            rating:
                                summaries.value?[channel.id]?.formattedAverage,
                            onTap: () => context.push('/channel/${channel.id}'),
                          );
                        }, childCount: result.items.length),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<String> values;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(l10n.all),
                    selected: selected == null,
                    onSelected: (_) => onSelected(null),
                  ),
                ),
                for (final value in values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(value),
                      selected: selected == value,
                      onSelected: (_) =>
                          onSelected(selected == value ? null : value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
