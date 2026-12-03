import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/country_flag.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../ratings/data/rating_providers.dart';
import '../application/catalog_providers.dart';
import '../application/discovery_providers.dart';
import '../domain/catalog_models.dart';

/// Lista filtrada por categoria ou país, com hero, filtros e paginação.
class ChannelListScreen extends ConsumerStatefulWidget {
  const ChannelListScreen({
    super.key,
    this.category,
    this.country,
    this.language,
  });

  final String? category;
  final String? country;
  final String? language;

  @override
  ConsumerState<ChannelListScreen> createState() => _ChannelListScreenState();
}

class _ChannelListScreenState extends ConsumerState<ChannelListScreen> {
  int _limit = 20;
  int _sort = 0; // 0 populares, 1 A-Z, 2 mais bem avaliados

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final query = CatalogQuery(
      category: widget.category,
      country: widget.country,
      language: widget.language,
      limit: _limit,
    );
    final page = ref.watch(catalogPageProvider(query));
    final facets = ref.watch(catalogFacetsProvider);
    final popular = ref.watch(popularChannelIdsProvider).value;
    final topRated = ref.watch(topRatedChannelIdsProvider).value;
    final summaries = ref.watch(allRatingSummariesProvider);
    final title =
        widget.category ?? widget.country?.toUpperCase() ?? l10n.liveChannels;

    return Scaffold(
      appBar: AppBar(leading: const AppBarLogo(), title: Text(title)),
      body: page.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: l10n.errorGeneric,
          onRetry: () => ref.invalidate(catalogManifestProvider),
        ),
        data: (result) {
          if (result.items.isEmpty) {
            return EmptyState(
              title: l10n.emptyTitle,
              message: l10n.emptyMessage,
              icon: Icons.live_tv_rounded,
            );
          }

          final items = List<CatalogChannel>.from(result.items);
          if (_sort == 1) {
            items.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          } else {
            final ranked = _sort == 2 ? topRated : popular;
            if (ranked != null && ranked.isNotEmpty) {
              final order = <String, int>{};
              for (final id in ranked) {
                order.putIfAbsent(id, () => order.length);
              }
              items.sort(
                (a, b) => (order[a.id] ?? order.length).compareTo(
                  order[b.id] ?? order.length,
                ),
              );
            }
          }

          return CustomScrollView(
            slivers: [
              // Hero com gradiente e contagem, como no protótipo.
              SliverToBoxAdapter(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colors.primaryContainer.withValues(alpha: 0.32),
                        colors.secondaryContainer.withValues(alpha: 0.10),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.live_tv_rounded, color: colors.primary),
                          const SizedBox(width: 8),
                          Text(
                            l10n.liveNow,
                            style: TextStyle(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${result.total} ${l10n.channelsFound}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              // Filtros rápidos e ordenação.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...facets.when(
                          data: (data) => data.categories.keys
                              .take(6)
                              .map(
                                (category) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    label: Text(category),
                                    selected: widget.category == category,
                                    onSelected: (_) =>
                                        context.go('/category/$category'),
                                  ),
                                ),
                              ),
                          loading: () => const <Widget>[],
                          error: (_, _) => const <Widget>[],
                        ),
                        ...facets.when(
                          data: (data) => data.countries.keys
                              .take(6)
                              .map(
                                (country) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    label: Text(
                                      '${countryFlag(country)} ${country.toUpperCase()}',
                                    ),
                                    selected: widget.country == country,
                                    onSelected: (_) =>
                                        context.go('/country/$country'),
                                  ),
                                ),
                              ),
                          loading: () => const <Widget>[],
                          error: (_, _) => const <Widget>[],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: [
                      Text(
                        l10n.sortBy,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: _sort,
                        items: [
                          DropdownMenuItem(
                            value: 0,
                            child: Text(l10n.sortMostPopular),
                          ),
                          DropdownMenuItem(value: 1, child: Text(l10n.sortAZ)),
                          DropdownMenuItem(
                            value: 2,
                            child: Text(l10n.highestRated),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _sort = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // Grade de 2 colunas como no protótipo de categoria.
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  delegate: SliverChildBuilderDelegate((_, index) {
                    final channel = items[index];
                    return ChannelCard(
                      channel: channel,
                      rating: summaries.value?[channel.id]?.formattedAverage,
                      onTap: () => context.push('/channel/${channel.id}'),
                    );
                  }, childCount: items.length),
                ),
              ),
              if (items.length < result.total)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: OutlinedButton(
                      onPressed: () => setState(() => _limit += 20),
                      child: Text(l10n.seeAll),
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}
