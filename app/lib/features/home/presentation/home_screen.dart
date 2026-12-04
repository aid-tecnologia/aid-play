import 'dart:async';

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../history/data/history_providers.dart';
import '../../history/domain/history_entry.dart';
import '../../../shared/widgets/aid_app_bar.dart';
import '../../../shared/widgets/channel_card.dart';
import '../../../shared/widgets/live_badge.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/application/discovery_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../player/application/player_providers.dart';
import '../../player/domain/video_player_port.dart';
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
    final labels =
        ref.watch(catalogLabelsProvider).value ?? CatalogLabels.empty;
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
      appBar: AidAppBar(
        title: l10n.home,
        showLogo: true,
        showSearch: true,
        showAvatar: true,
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
                  showActionIcon: false,
                  showLiveDot: true,
                ),
                _FeaturedRail(
                  channels: active.take(5).toList(),
                  ratingFor: ratingFor,
                  onTap: (channel) => context.push('/channel/${channel.id}'),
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
                                  label: Text(labels.categoryName(category)),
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
                                    '${labels.flag(country)} ${labels.countryName(country)}',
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
                  actionLabel: l10n.history,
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
                            context.push('/channel/${recent[index].channelId}'),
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

/// Rail "No ar agora" com prévia ao vivo do card centralizado.
///
/// Só um stream é reproduzido por vez, sem áudio; ao rolar ou sair da Home a
/// prévia é liberada e volta para a logo. ADR-011.
class _FeaturedRail extends ConsumerStatefulWidget {
  const _FeaturedRail({
    required this.channels,
    required this.ratingFor,
    required this.onTap,
  });

  final List<CatalogChannel> channels;
  final String? Function(String id) ratingFor;
  final ValueChanged<CatalogChannel> onTap;

  @override
  ConsumerState<_FeaturedRail> createState() => _FeaturedRailState();
}

class _FeaturedRailState extends ConsumerState<_FeaturedRail> {
  static const double _cardWidth = 280;
  static const double _spacing = 12;

  final _controller = ScrollController();
  Timer? _idle;
  bool _scrolling = false;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _idle?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    _idle?.cancel();
    if (!_scrolling) setState(() => _scrolling = true);
    _idle = Timer(const Duration(milliseconds: 250), _settle);
  }

  void _settle() {
    if (!mounted) return;
    setState(() {
      _scrolling = false;
      if (_controller.hasClients && widget.channels.isNotEmpty) {
        final raw = _controller.offset / (_cardWidth + _spacing);
        _activeIndex = raw.round().clamp(0, widget.channels.length - 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    final previewEnabled = ref.watch(heroPreviewEnabledProvider);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        final onHome =
            router.routerDelegate.currentConfiguration.uri.path == '/';
        final previewing = previewEnabled && onHome && !_scrolling;
        return SizedBox(
          height: 240,
          child: ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: widget.channels.length,
            separatorBuilder: (_, _) => const SizedBox(width: _spacing),
            itemBuilder: (_, index) {
              final channel = widget.channels[index];
              final active = previewing && index == _activeIndex;
              return ChannelCard(
                channel: channel,
                width: _cardWidth,
                rating: widget.ratingFor(channel.id),
                media: active
                    ? _HeroVideo(
                        key: ValueKey('hero-${channel.id}'),
                        channel: channel,
                        enabled: active,
                      )
                    : null,
                onTap: () => widget.onTap(channel),
              );
            },
          ),
        );
      },
    );
  }
}

/// Prévia de vídeo de um destaque. Mostra a logo enquanto prepara e em caso
/// de falha; ao ser desabilitada, pausa.
class _HeroVideo extends ConsumerStatefulWidget {
  const _HeroVideo({super.key, required this.channel, required this.enabled});

  final CatalogChannel channel;
  final bool enabled;

  @override
  ConsumerState<_HeroVideo> createState() => _HeroVideoState();
}

class _HeroVideoState extends ConsumerState<_HeroVideo> {
  VideoPlayerPort? _port;
  StreamSubscription<PlayerState>? _subscription;
  PlaybackStatus _status = PlaybackStatus.initial;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) unawaited(_start());
  }

  @override
  void didUpdateWidget(covariant _HeroVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      unawaited(_start());
    } else if (!widget.enabled && oldWidget.enabled) {
      unawaited(_port?.pause());
    }
  }

  Future<void> _start() async {
    final existing = _port;
    if (existing != null) {
      if (!mounted || !widget.enabled) return;
      await existing.play();
      return;
    }
    final provider = videoPlayerPortProvider(widget.channel.id);
    // Recria o controller caso a prévia já tenha sido liberada antes.
    ref.invalidate(provider);
    final port = ref.read(provider);
    _port = port;
    _subscription = port.state.listen((state) {
      if (mounted) setState(() => _status = state.status);
    });
    await port.setVolume(0);
    final streams = await ref.read(
      streamSourcesProvider(widget.channel.id).future,
    );
    if (!mounted || streams.isEmpty) return;
    await port.prepare(streams.first.url);
    // O controller só existe após `prepare`; reforça o mudo da prévia.
    await port.setVolume(0);
    if (!mounted || !widget.enabled) return;
    await port.play();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _port?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final port = _port;
    final showVideo =
        port != null &&
        _status != PlaybackStatus.initial &&
        _status != PlaybackStatus.loading &&
        _status != PlaybackStatus.error;
    if (!showVideo) return ChannelCover(logo: widget.channel.logo);
    return ColoredBox(color: Colors.black, child: port.buildView());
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
