import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/country_flag.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/application/discovery_providers.dart';
import '../../catalog/domain/catalog_models.dart';

/// Tela inicial com dados reais do catálogo.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final query = const CatalogQuery(limit: 10);
    final page = ref.watch(catalogPageProvider(query));
    final facets = ref.watch(catalogFacetsProvider);
    final topRated = switch (ref.watch(topRatedChannelIdsProvider)) {
      AsyncData(:final value) => value,
      _ => const <String>[],
    };
    final topPage = ref.watch(
      catalogPageProvider(const CatalogQuery(limit: 100)),
    );
    final topChannels = switch (topPage) {
      AsyncData(:final value) => value.items,
      _ => const <CatalogChannel>[],
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        leadingWidth: 52,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              color: colors.primary,
              size: 22,
            ),
          ),
        ),
        title: Text(l10n.home),
        actions: [
          IconButton(
            tooltip: l10n.explore,
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.go('/explore'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: colors.surfaceContainerHigh,
              child: Icon(
                Icons.person_rounded,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      body: page.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: '$error',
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
          final active = result.items.where((item) => item.active).toList();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(catalogManifestProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                SectionHeader(
                  title: l10n.featuredLive,
                  actionLabel: l10n.onAirNow,
                  onAction: () => context.go('/explore'),
                ),
                SizedBox(
                  height: 240,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: active.take(5).length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, index) => ChannelCard(
                      channel: active[index],
                      width: 280,
                      onTap: () => context.push('/channel/${active[index].id}'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: facets.when(
                      data: (data) => data.categories.keys
                          .take(6)
                          .map(
                            (category) => ActionChip(
                              label: Text(category),
                              onPressed: () =>
                                  context.go('/category/$category'),
                            ),
                          )
                          .toList(),
                      loading: () => const <Widget>[],
                      error: (_, _) => const <Widget>[],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: facets.when(
                      data: (data) => data.countries.keys
                          .take(6)
                          .map(
                            (country) => ActionChip(
                              label: Text(
                                '${countryFlag(country)} ${country.toUpperCase()}',
                              ),
                              onPressed: () => context.go('/country/$country'),
                            ),
                          )
                          .toList(),
                      loading: () => const <Widget>[],
                      error: (_, _) => const <Widget>[],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: l10n.popularChannels,
                  actionLabel: l10n.seeAll,
                  onAction: () => context.go('/explore'),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: result.items.take(8).length,
                  itemBuilder: (_, index) {
                    final channel = result.items[index];
                    return ChannelCard(
                      channel: channel,
                      onTap: () => context.push('/channel/${channel.id}'),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: l10n.topRatedChannels,
                  actionLabel: l10n.seeAll,
                  onAction: () => context.go('/explore'),
                ),
                if (topRated.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      l10n.noRatings,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  )
                else
                  SizedBox(
                    height: 240,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: topRated.take(8).length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, index) {
                        final id = topRated[index];
                        final channel = topChannels
                            .where((item) => item.id == id)
                            .toList();
                        if (channel.isEmpty) return const SizedBox.shrink();
                        return ChannelCard(
                          channel: channel.first,
                          width: 280,
                          onTap: () => context.push('/channel/$id'),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
