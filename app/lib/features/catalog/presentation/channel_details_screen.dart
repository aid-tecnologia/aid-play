import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../comments/presentation/comments_section.dart';
import '../../favorites/data/favorites_providers.dart';
import '../../lists/presentation/add_to_list_sheet.dart';
import '../../favorites/domain/favorite_channel.dart';
import '../../ratings/data/rating_providers.dart';
import '../../ratings/presentation/rate_review_modal.dart';
import '../../../shared/utils/country_flag.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/live_badge.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../../shared/widgets/unavailable_badge.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog_models.dart';

/// Detalhes do canal, fiel ao protótipo `aid_play_channel_details`.
/// Avaliações e favoritos persistentes chegam nas Fases 4 e 5.
class ChannelDetailsScreen extends ConsumerStatefulWidget {
  const ChannelDetailsScreen({super.key, required this.channelId});

  final String channelId;

  @override
  ConsumerState<ChannelDetailsScreen> createState() =>
      _ChannelDetailsScreenState();
}

class _ChannelDetailsScreenState extends ConsumerState<ChannelDetailsScreen> {
  Future<void> _toggleFavorite(CatalogChannel data) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = await ref.read(favoriteRepositoryProvider.future);
    final isFavorite =
        ref.read(favoritesStreamProvider).value?.any(
          (item) => item.id == data.id,
        ) ??
        false;
    if (isFavorite) {
      await repository.remove(data.id);
    } else {
      await repository.add(
        FavoriteChannel(
          id: data.id,
          name: data.name,
          logo: data.logo,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isFavorite ? l10n.favoriteRemoved : l10n.favoriteAdded),
        ),
      );
    }
  }

  /// Hero do protótipo: banner com gradiente (a foto do spec segue como
  /// limitação — o catálogo não tem imagens), badge LIVE/indisponível, share
  /// flutuante e identidade centralizada com o logo transbordando o banner.
  Widget _buildHero(BuildContext context, CatalogChannel data) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isFavorite =
        ref.watch(favoritesStreamProvider).value?.any(
          (item) => item.id == data.id,
        ) ??
        false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 208,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.primaryContainer.withValues(alpha: 0.32),
                    colors.surfaceContainer,
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: data.active
                  ? const LiveBadge()
                  : const UnavailableBadge(),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: _HeroFloatingButton(
                tooltip: l10n.shareHint,
                icon: Icons.ios_share_rounded,
                background: colors.surface.withValues(alpha: 0.80),
                iconColor: colors.onSurface,
                onTap: () => SharePlus.instance.share(
                  ShareParams(text: '${l10n.appName}: ${data.name}'),
                ),
              ),
            ),
            // Logo 96×96 do spec, metade sobre o banner (`-mt-12`).
            Positioned(
              left: 0,
              right: 0,
              bottom: -48,
              child: Center(
                child: Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: colors.shadow.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: data.logo.isEmpty
                      ? Icon(Icons.live_tv_rounded, color: colors.primary)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            data.logo,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.live_tv_rounded,
                              color: colors.primary,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
        // Compensa o logo transbordante + respiro do spec (mb-space-sm).
        const SizedBox(height: 48 + 16),
        Text(
          data.name,
          textAlign: TextAlign.center,
          style: textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              label: Text(
                '${countryFlag(data.country)} ${data.country.toUpperCase()}',
              ),
            ),
            ...data.languages.map((item) => Chip(label: Text(item))),
            ...data.categories.map(
              (item) => ActionChip(
                label: Text(item),
                onPressed: () => context.go('/category/$item'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: data.active
                      ? () => context.push('/player/${data.id}')
                      : null,
                  icon: Icon(
                    data.active
                        ? Icons.play_arrow_rounded
                        : Icons.wifi_off_rounded,
                  ),
                  label: Text(
                    data.active ? l10n.watchLive : l10n.brokenStream,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _HeroFloatingButton(
              tooltip: l10n.favoriteHint,
              icon: isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              iconColor: isFavorite ? colors.primary : colors.onSurface,
              background: colors.surfaceContainerHigh,
              size: 48,
              borderRadius: 12,
              onTap: () => _toggleFavorite(data),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => AddToListSheet.show(context, channelId: data.id),
            icon: const Icon(Icons.playlist_add_rounded),
            label: Text(l10n.addToList),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final channel = ref.watch(channelDetailsProvider(widget.channelId));
    final summary = ref.watch(ratingSummaryProvider(widget.channelId));
    final allSummaries = ref.watch(allRatingSummariesProvider).value;
    final channelData = switch (channel) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final firstCategory =
        channelData != null && channelData.categories.isNotEmpty
        ? channelData.categories.first
        : null;
    final similar = ref.watch(
      catalogPageProvider(CatalogQuery(category: firstCategory, limit: 7)),
    );
    final streams = ref.watch(streamSourcesProvider(widget.channelId));
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarLogo(),
        title: Text(l10n.channelDetails),
      ),
      body: channel.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: l10n.errorGeneric,
          onRetry: () =>
              ref.invalidate(channelDetailsProvider(widget.channelId)),
        ),
        data: (data) {
          if (data == null) {
            return EmptyState(
              title: l10n.emptyTitle,
              message: l10n.emptyMessage,
              icon: Icons.live_tv_rounded,
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _buildHero(context, data),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => RateReviewModal(
                          channelId: data.id,
                          channelName: data.name,
                          channelLogo: data.logo,
                          channelMeta: data.metaLine,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.star_rate_rounded,
                                  color: colors.tertiary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.viewerRatings,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(
                                        '${summary.average.toStringAsFixed(1)} ★ • ${summary.count} ${l10n.ratingCount}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => context.push(
                                    '/channel/${data.id}/reviews',
                                  ),
                                  child: Text(l10n.reviews),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Column(
                                  children: [
                                    Text(
                                      summary.formattedAverage,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            color: colors.tertiary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      l10n.outOfFive,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    children: [
                                      for (var score = 5; score >= 1; score--)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 1.5,
                                          ),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 10,
                                                child: Text(
                                                  '$score',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  child:
                                                      LinearProgressIndicator(
                                                        value: summary
                                                            .percentage(
                                                              score,
                                                            ),
                                                        minHeight: 5,
                                                        backgroundColor: colors
                                                            .surfaceContainerHighest,
                                                        color: colors.tertiary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  l10n.streams,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              streams.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingState(),
                ),
                error: (error, _) => ErrorState(message: l10n.errorGeneric),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      title: l10n.noStreams,
                      message: l10n.emptyMessage,
                      icon: Icons.wifi_off_rounded,
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) => ListTile(
                      leading: const Icon(Icons.play_circle_outline_rounded),
                      title: Text(items[index].name),
                      subtitle: Text(items[index].format.toUpperCase()),
                      onTap: () => context.push('/player/${data.id}'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              CommentsSection(channelId: data.id),
              const SizedBox(height: 24),
              SectionHeader(title: l10n.similarChannels),
              similar.when(
                data: (page) {
                  final items = page.items
                      .where((item) => item.id != data.id)
                      .take(6)
                      .toList();
                  if (items.isEmpty) return const SizedBox.shrink();
                  return SizedBox(
                    height: 200,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, index) => ChannelCard(
                        channel: items[index],
                        rating: allSummaries?[items[index].id]?.formattedAverage,
                        // Spec: cartões w-40 (160px) no rail horizontal.
                        width: 160,
                        onTap: () =>
                            context.push('/channel/${items[index].id}'),
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Botão flutuante do hero: share circular (spec) e favorito quadrado.
class _HeroFloatingButton extends StatelessWidget {
  const _HeroFloatingButton({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.iconColor,
    required this.onTap,
    this.size = 40,
    this.borderRadius = 20,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 20, color: iconColor),
          ),
        ),
      ),
    );
  }
}
