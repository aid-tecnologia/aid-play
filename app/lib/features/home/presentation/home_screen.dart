import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../history/data/history_providers.dart';
import '../../history/domain/history_entry.dart';
import '../../../shared/utils/country_flag.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/live_badge.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/application/discovery_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../ratings/data/rating_providers.dart';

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
    final recent =
        (ref.watch(historyStreamProvider).value ?? const <HistoryEntry>[])
            .take(8)
            .toList();
    final summaries = ref.watch(allRatingSummariesProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        leadingWidth: 52,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const AppLogo(size: 40),
          ),
        ),
        title: Text(l10n.home),
        actions: [
          IconButton(
            tooltip: l10n.explore,
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/explore'),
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
          final active = result.items.where((item) => item.active).toList();
          String? ratingFor(String id) =>
              summaries.value?[id]?.formattedAverage;
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(catalogManifestProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                SectionHeader(
                  title: l10n.featuredLive,
                  actionLabel: l10n.onAirNow,
                  onAction: () => context.push('/explore'),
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
                      rating: ratingFor(active[index].id),
                      onTap: () => context.push('/channel/${active[index].id}'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Duas linhas roláveis, como no protótipo (#category-pills
                // e #country-pills com overflow-x-auto).
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: facets.when(
                        data: (data) => data.categories.keys
                            .map(
                              (category) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  label: Text(category),
                                  onPressed: () =>
                                      context.push('/category/$category'),
                                ),
                              ),
                            )
                            .toList(),
                        loading: () => const <Widget>[],
                        error: (_, _) => const <Widget>[],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: facets.when(
                        data: (data) => data.countries.keys
                            .map(
                              (country) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  label: Text(
                                    '${countryFlag(country)} ${country.toUpperCase()}',
                                  ),
                                  onPressed: () =>
                                      context.push('/country/$country'),
                                ),
                              ),
                            )
                            .toList(),
                        loading: () => const <Widget>[],
                        error: (_, _) => const <Widget>[],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: l10n.popularChannels,
                  actionLabel: l10n.seeAll,
                  onAction: () => context.push('/explore'),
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
                      rating: ratingFor(channel.id),
                      onTap: () => context.push('/channel/${channel.id}'),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: l10n.topRatedChannels,
                  actionLabel: l10n.seeAll,
                  onAction: () => context.push('/explore'),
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
                      itemBuilder: (_, index) =>
                          _TopRatedCard(channelId: topRated[index]),
                    ),
                  ),
                const SizedBox(height: 16),
                SectionHeader(
                  key: const Key('recently-watched-section'),
                  title: l10n.recentlyWatched,
                  actionLabel: l10n.seeAll,
                  onAction: () => context.push('/history'),
                ),
                if (recent.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      l10n.noHistory,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  )
                else
                  SizedBox(
                    height: 178,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: recent.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, index) => _RecentCard(
                        entry: recent[index],
                        onTap: () =>
                            context.push('/player/${recent[index].channelId}'),
                      ),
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

class _TopRatedCard extends ConsumerWidget {
  const _TopRatedCard({required this.channelId});

  final String channelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channel = ref.watch(channelDetailsProvider(channelId));
    final rating = ref
        .watch(allRatingSummariesProvider)
        .value?[channelId]
        ?.formattedAverage;
    return switch (channel) {
      AsyncData(:final value) when value != null => SizedBox(
        width: 280,
        child: ChannelCard(
          channel: value,
          rating: rating,
          width: 280,
          onTap: () => context.push('/channel/$channelId'),
        ),
      ),
      _ => const SizedBox(
        width: 280,
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

/// Item do rail "Assistidos recentemente" no formato do protótipo:
/// capa 16:9 com badge LIVE, nome e categoria/nota.
class _RecentCard extends ConsumerWidget {
  const _RecentCard({required this.entry, required this.onTap});

  final HistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final channel = ref.watch(channelDetailsProvider(entry.channelId)).value;
    final rating = ref
        .watch(allRatingSummariesProvider)
        .value?[entry.channelId]
        ?.formattedAverage;
    final category = (channel?.categories.isNotEmpty ?? false)
        ? channel!.categories.first
        : l10n.continueWatching;

    return SizedBox(
      width: 176,
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('recent-channel-${entry.channelId}'),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: colors.surfaceContainerHigh,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: entry.logo.isEmpty
                            ? Icon(Icons.live_tv_rounded, color: colors.primary)
                            : Image.network(
                                entry.logo,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.live_tv_rounded,
                                  color: colors.primary,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const Positioned(top: 8, left: 8, child: LiveBadge()),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (rating != null) ...[
                          Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: colors.tertiary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            rating,
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.tertiary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
