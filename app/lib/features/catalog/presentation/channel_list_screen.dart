import 'dart:async';

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/aid_app_bar.dart';
import 'package:aid_play/shared/widgets/pulsing_dot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/catalog_filter_row.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../favorites/data/favorites_providers.dart';
import '../../favorites/domain/favorite_channel.dart';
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
  String? _category;
  String? _country;
  String? _language;

  @override
  void initState() {
    super.initState();
    // O filtro da rota é só o ponto de partida (deep-link); as pills
    // refiltram a mesma lista em memória, sem empilhar novas telas (ADR-011).
    _category = widget.category;
    _country = widget.country;
    _language = widget.language;
  }

  void _selectCategory(String? value) {
    setState(() {
      _category = value;
      _limit = 20;
    });
  }

  void _selectCountry(String? value) {
    setState(() {
      _country = value;
      _limit = 20;
    });
  }

  void _selectLanguage(String? value) {
    setState(() {
      _language = value;
      _limit = 20;
    });
  }

  /// Coração do card (spec `aid_play_category_details`): favorita direto
  /// da grade, com o mesmo repositório da tela de detalhes.
  Future<void> _toggleFavorite(CatalogChannel channel) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = await ref.read(favoriteRepositoryProvider.future);
    final isFavorite =
        ref
            .read(favoritesStreamProvider)
            .value
            ?.any((item) => item.id == channel.id) ??
        false;
    if (isFavorite) {
      await repository.remove(channel.id);
    } else {
      await repository.add(
        FavoriteChannel(
          id: channel.id,
          name: channel.name,
          logo: channel.logo,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    }
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(isFavorite ? l10n.favoriteRemoved : l10n.favoriteAdded),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final query = CatalogQuery(
      category: _category,
      country: _country,
      language: _language,
      limit: _limit,
    );
    final page = ref.watch(catalogPageProvider(query));
    final facets = ref.watch(catalogFacetsProvider);
    final labels =
        ref.watch(catalogLabelsProvider).value ?? CatalogLabels.empty;
    final popular = ref.watch(popularChannelIdsProvider).value;
    final topRated = ref.watch(topRatedChannelIdsProvider).value;
    final summaries = ref.watch(allRatingSummariesProvider);
    final favorites = ref.watch(favoritesStreamProvider);
    final title = _category != null
        ? labels.categoryName(_category!)
        : _country != null
        ? '${labels.flag(_country!)} ${labels.countryName(_country!)}'
        : l10n.liveChannels;

    return Scaffold(
      appBar: AidAppBar(title: title, showBack: true, showAvatar: true),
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
                          const Spacer(),
                          // Pill de contagem do protótipo (secondary/15 + ponto).
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.secondary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PulsingDot(size: 6, color: colors.secondary),
                                const SizedBox(width: 6),
                                Text(
                                  '${result.total} ${l10n.channelsFound}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
              // Filtros rápidos e ordenação.
              SliverToBoxAdapter(
                child: facets.when(
                  data: (data) => Column(
                    children: [
                      CatalogFilterRow(
                        label: l10n.filterByCategory,
                        values: data.categories.keys.toList(),
                        labelFor: labels.categoryName,
                        selected: _category,
                        onSelected: _selectCategory,
                      ),
                      CatalogFilterRow(
                        label: l10n.filterByCountry,
                        values: data.countries.keys.toList(),
                        labelFor: (code) =>
                            '${labels.flag(code)} ${labels.countryName(code)}',
                        selected: _country,
                        onSelected: _selectCountry,
                      ),
                      CatalogFilterRow(
                        label: l10n.filterByLanguage,
                        values: data.languages.keys.toList(),
                        labelFor: labels.languageName,
                        selected: _language,
                        onSelected: _selectLanguage,
                      ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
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
                      isFavorite: favorites.value?.any(
                        (item) => item.id == channel.id,
                      ),
                      onToggleFavorite: () =>
                          unawaited(_toggleFavorite(channel)),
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
