import 'dart:async';
import 'dart:ui' as ui;

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/telemetry/app_telemetry.dart';
import '../../../shared/utils/country_flag.dart';
import '../../../shared/widgets/live_badge.dart';
import '../../../shared/widgets/pulsing_dot.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../favorites/data/favorites_providers.dart';
import '../../favorites/domain/favorite_channel.dart';
import '../../history/data/history_providers.dart';
import '../../history/domain/history_entry.dart';
import '../../ratings/data/rating_providers.dart';
import '../../ratings/presentation/rate_review_modal.dart';
import '../../ratings/presentation/star_row.dart';
import '../application/player_providers.dart';
import '../domain/video_player_port.dart';

/// Player ao vivo com fallback de fontes, fullscreen e controles (ADR-005).
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.channelId});

  final String channelId;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final VideoPlayerPort _port;
  StreamSubscription<PlayerState>? _subscription;
  Timer? _bufferingTimer;
  Timer? _errorTimer;
  Timer? _controlsTimer;
  bool _controlsVisible = true;
  Future<void> _preparing = Future.value();
  int _prepareGeneration = 0;
  List<CatalogStream> _streams = const [];
  int _sourceIndex = 0;
  PlayerState _playerState = const PlayerState(PlaybackStatus.initial);
  bool _isFullscreen = false;
  bool _historyRecorded = false;
  final _failedSources = <int>{};

  static const _fallbackTimeout = Duration(seconds: 8);
  static const _controlsTimeout = Duration(seconds: 4);

  /// Rodadas completas de tentativa sobre todas as fontes antes de
  /// desistir: falhas transitórias (rede oscilando) merecem nova volta.
  static const _maxRounds = 3;
  int _round = 0;
  static const _iconShadow = <Shadow>[
    Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black54),
  ];

  @override
  void initState() {
    super.initState();
    ref.invalidate(videoPlayerPortProvider(widget.channelId));
    _port = ref.read(videoPlayerPortProvider(widget.channelId));
    _subscription = _port.state.listen(_onPlayerState);
    unawaited(WakelockPlus.enable());
  }

  void _onPlayerState(PlayerState state) {
    if (!mounted) return;
    setState(() => _playerState = state);
    switch (state.status) {
      case PlaybackStatus.ready:
        _bufferingTimer?.cancel();
        // A fonte atual funciona: falhas anteriores podem ter sido
        // transitórias — nova rodada tem orçamento cheio de novo.
        _failedSources.clear();
        _round = 0;
        _showControls();
        unawaited(
          AppTelemetry.logEvent('first_frame', {
            'channel_id': widget.channelId,
            'source_index': _sourceIndex,
          }),
        );
      case PlaybackStatus.buffering:
        _startBufferingTimer();
      case PlaybackStatus.error:
        _bufferingTimer?.cancel();
        _errorTimer?.cancel();
        _errorTimer = Timer(const Duration(milliseconds: 500), _useNextSource);
      case _:
        break;
    }
  }

  void _startBufferingTimer() {
    _bufferingTimer?.cancel();
    _bufferingTimer = Timer(_fallbackTimeout, _useNextSource);
  }

  /// Mostra o botão de play/pause ao tocar no vídeo e o esconde durante a
  /// reprodução, como em players de TV (pausado ele permanece visível).
  void _showControls() {
    if (!mounted) return;
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _controlsTimer?.cancel();
    _controlsTimer = Timer(_controlsTimeout, () {
      if (!mounted || !_port.isPlaying) return;
      setState(() => _controlsVisible = false);
    });
  }

  void _useNextSource() {
    if (!mounted || _streams.isEmpty) return;
    _failedSources.add(_sourceIndex);
    // 1) Próxima fonte ainda não tentada nesta rodada (o wrap-around cobre
    // as que vêm antes da atual).
    for (var offset = 1; offset < _streams.length; offset++) {
      final next = (_sourceIndex + offset) % _streams.length;
      if (_failedSources.contains(next)) continue;
      _fallbackTo(next);
      return;
    }
    // 2) Todas falharam nesta rodada: se ainda houver orçamento, recomeça
    // da Fonte 1 — falhas podem ser transitórias (rede oscilando), e o
    // fallback antigo só avançava, sem nunca voltar (e2e-report.md).
    if (_round + 1 < _maxRounds) {
      _round++;
      _failedSources.clear();
      final next = (_sourceIndex + 1) % _streams.length;
      _fallbackTo(next);
    }
  }

  void _fallbackTo(int next) {
    unawaited(
      AppTelemetry.logEvent('source_fallback', {
        'channel_id': widget.channelId,
        'from_source': _sourceIndex,
        'to_source': next,
        'round': _round,
      }),
    );
    unawaited(_prepare(next));
  }

  Future<void> _prepare(int index) async {
    if (index >= _streams.length) return;
    _bufferingTimer?.cancel();
    _errorTimer?.cancel();
    final generation = ++_prepareGeneration;
    if (mounted) {
      setState(() {
        _sourceIndex = index;
        _playerState = const PlayerState(PlaybackStatus.loading);
      });
    }

    // Serializa os preparos e ignora eventos de gerações antigas.
    _preparing = _preparing.then((_) async {
      await _port.prepare(_streams[index].url);
      if (generation != _prepareGeneration || !mounted) return;
      await _port.play();
      if (generation != _prepareGeneration || !mounted) return;
      unawaited(
        AppTelemetry.logEvent('playback_start', {
          'channel_id': widget.channelId,
          'source_index': index,
        }),
      );
    });
    await _preparing;
  }

  Future<void> _togglePlay() async {
    if (_port.isPlaying) {
      await _port.pause();
    } else {
      await _port.play();
    }
    if (mounted) {
      setState(() {});
      _showControls();
    }
  }

  Future<void> _enterFullscreen() async {
    if (mounted) setState(() => _isFullscreen = true);
    _showControls();
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _exitFullscreen() async {
    if (mounted) setState(() => _isFullscreen = false);
    _showControls();
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _prepareGeneration++;
    _bufferingTimer?.cancel();
    _errorTimer?.cancel();
    _controlsTimer?.cancel();
    _subscription?.cancel();
    unawaited(WakelockPlus.disable());
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    _port.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streamsAsync = ref.watch(streamSourcesProvider(widget.channelId));
    if (streamsAsync case AsyncData(:final value)) {
      if (_streams.isEmpty && value.isNotEmpty) {
        _streams = value;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_prepare(0));
        });
      }
    }

    if (_isFullscreen) return _buildFullscreen(context);
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final channel = ref.watch(channelDetailsProvider(widget.channelId));
    final channelData = switch (channel) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final related = ref.watch(
      catalogPageProvider(const CatalogQuery(limit: 5)),
    );
    final favorites = ref.watch(favoritesStreamProvider);
    final ratingSummary = ref.watch(ratingSummaryProvider(widget.channelId));
    final upNextRatings = ref.watch(allRatingSummariesProvider).value;
    final isFavorite =
        favorites.value?.any((item) => item.id == widget.channelId) ?? false;

    if (channelData != null && !_historyRecorded) {
      _historyRecorded = true;
      unawaited(_recordHistory(channelData));
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarLogo(),
        title: Text(l10n.livePlayer),
        actions: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: const Icon(Icons.person_rounded, size: 20),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildVideo(l10n, channelData?.name ?? ''),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildChannelInfo(
                context,
                channelData,
                l10n,
                isFavorite: isFavorite,
                ratingSummary: ratingSummary,
                onToggleFavorite: () => unawaited(_toggleFavorite(channelData)),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildSources(l10n),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.upNext,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            related.when(
              data: (page) => Column(
                children: page.items
                    .where((item) => item.id != widget.channelId)
                    .take(4)
                    .map(
                      (item) => Card(
                        child: ListTile(
                          leading: SizedBox(
                            width: 56,
                            height: 40,
                            child: item.logo.isEmpty
                                ? const Icon(Icons.live_tv_rounded)
                                : Image.network(
                                    item.logo,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) =>
                                        const Icon(Icons.live_tv_rounded),
                                  ),
                          ),
                          title: Row(
                            children: [
                              Flexible(child: Text(item.name)),
                              if (item.active) const LiveBadge(),
                            ],
                          ),
                          subtitle: Text(
                            '${countryFlag(item.country)} ${item.categories.isEmpty ? '' : item.categories.first}'
                            '${upNextRatings?[item.id]?.formattedAverage == null ? '' : '  ★ ${upNextRatings![item.id]!.formattedAverage}'}',
                          ),
                          trailing: const Icon(
                            Icons.play_circle_outline_rounded,
                          ),
                          onTap: () => context.push('/player/${item.id}'),
                        ),
                      ),
                    )
                    .toList(),
              ),
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(message: l10n.errorGeneric),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideo(AppLocalizations l10n, String title) {
    // Card de vídeo arredondado com margens, como no protótipo
    // (`aspect-video rounded-xl` dentro de `px-margin`). O fullscreen
    // permanece full-bleed.
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              Positioned.fill(child: _port.buildView()),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _showControls,
                ),
              ),
              // Scrim de legibilidade dos controles sobre o vídeo.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black54,
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black54,
                        ],
                        stops: const [0, 0.25, 0.65, 1],
                      ),
                    ),
                  ),
                ),
              ),
              if (_playerState.status == PlaybackStatus.error)
                _VideoError(
                  message: l10n.playbackError,
                  detail: _playerState.message,
                  onRetry: () => unawaited(_prepare(_sourceIndex)),
                  label: l10n.retrySource,
                )
              else if (_playerState.status == PlaybackStatus.loading ||
                  _playerState.status == PlaybackStatus.buffering)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        l10n.buffering,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                )
              else if (_controlsVisible)
                Center(
                  child: IconButton(
                    iconSize: 42,
                    color: Colors.white,
                    icon: Icon(
                      _port.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      shadows: _iconShadow,
                    ),
                    onPressed: _togglePlay,
                  ),
                ),
              if (_controlsVisible)
                Positioned(
                  top: 12,
                  left: 12,
                  child: _GlassPill(
                    // Spec: bg-error/90 com ponto pulsante on-error.
                    color: colors.error.withValues(alpha: 0.90),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PulsingDot(size: 6, color: colors.onError),
                        const SizedBox(width: 6),
                        Text(
                          l10n.liveNow.toUpperCase(),
                          style: TextStyle(
                            color: colors.onError,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_controlsVisible)
                Positioned(
                  top: 12,
                  right: 12,
                  child: _GlassPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.hd_rounded,
                          size: 15,
                          color: colors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'HD 1080p • ${l10n.source} ${_sourceIndex + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_controlsVisible && title.isNotEmpty)
                Positioned(
                  bottom: 12,
                  left: 12,
                  right: 64,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.onAirNow.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              if (_controlsVisible)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: IconButton(
                    tooltip: _isFullscreen
                        ? l10n.exitFullscreen
                        : l10n.fullscreen,
                    color: Colors.white,
                    icon: Icon(
                      _isFullscreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      shadows: _iconShadow,
                    ),
                    onPressed: () => unawaited(
                      _isFullscreen ? _exitFullscreen() : _enterFullscreen(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordHistory(CatalogChannel channel) async {
    final repository = await ref.read(historyRepositoryProvider.future);
    await repository.record(
      HistoryEntry(
        channelId: channel.id,
        name: channel.name,
        logo: channel.logo,
        watchedAt: DateTime.now().toUtc(),
      ),
    );
    unawaited(
      AppTelemetry.logEvent('history_recorded', {'channel_id': channel.id}),
    );
  }

  Future<void> _toggleFavorite(CatalogChannel? channel) async {
    if (channel == null) return;
    final l10n = AppLocalizations.of(context)!;
    final repository = await ref.read(favoriteRepositoryProvider.future);
    final isFavorite = await repository.isFavorite(channel.id);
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isFavorite ? l10n.favoriteRemoved : l10n.favoriteAdded),
        ),
      );
    }
  }

  Widget _buildChannelInfo(
    BuildContext context,
    CatalogChannel? channel,
    AppLocalizations l10n, {
    required bool isFavorite,
    required RatingSummary ratingSummary,
    required VoidCallback onToggleFavorite,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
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
              CircleAvatar(
                backgroundColor: colors.surfaceContainerHigh,
                child: channel?.logo.isNotEmpty == true
                    ? ClipOval(
                        child: Image.network(
                          channel!.logo,
                          width: 40,
                          height: 40,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.live_tv_rounded),
                        ),
                      )
                    : const Icon(Icons.live_tv_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel?.name ?? l10n.channelsFound,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      channel?.categories.isEmpty ?? true
                          ? ''
                          : channel!.categories.first,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (channel?.active ?? false) const LiveBadge(),
              IconButton(
                tooltip: l10n.favoriteHint,
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                color: isFavorite ? colors.primary : null,
                onPressed: onToggleFavorite,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RateReviewModal(
                  channelId: widget.channelId,
                  channelName: channel?.name,
                  channelLogo: channel?.logo,
                  channelMeta: channel?.metaLine,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.star_rate_rounded, color: colors.tertiary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.rateChannel),
                        Text(
                          '${ratingSummary.average.toStringAsFixed(1)} ★ • ${ratingSummary.count} ${l10n.ratingCount}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  // Estrelas inline do protótipo (média do canal).
                  StarRow(score: ratingSummary.average.round(), size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSources(AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.streamSources,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Spacer(),
            Icon(Icons.circle, size: 8, color: colors.secondary),
            const SizedBox(width: 6),
            Text(
              l10n.lowLatency,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.secondary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_streams.isEmpty)
          Text(l10n.noSources, style: Theme.of(context).textTheme.bodyMedium)
        else
          Wrap(
            spacing: 8,
            children: List.generate(_streams.length, (index) {
              final selected = index == _sourceIndex;
              return ChoiceChip(
                label: Text(
                  '${l10n.source} ${index + 1} • ${_streams[index].format.toUpperCase()}',
                ),
                selected: selected,
                onSelected: (_) {
                  _failedSources.clear();
                  _round = 0;
                  unawaited(_prepare(index));
                },
              );
            }),
          ),
      ],
    );
  }

  Widget _buildFullscreen(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _port.buildView(),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _showControls,
            ),
          ),
          if (_playerState.status == PlaybackStatus.error)
            _VideoError(
              message: AppLocalizations.of(context)!.playbackError,
              detail: _playerState.message,
              onRetry: () => unawaited(_prepare(_sourceIndex)),
              label: AppLocalizations.of(context)!.retrySource,
            ),
          if (_controlsVisible)
            Center(
              child: IconButton(
                iconSize: 42,
                color: Colors.white,
                icon: Icon(
                  _port.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  shadows: _iconShadow,
                ),
                onPressed: _togglePlay,
              ),
            ),
          if (_controlsVisible)
            Positioned(
              top: 24,
              left: 24,
              child: IconButton(
                tooltip: AppLocalizations.of(context)!.exitFullscreen,
                color: Colors.white,
                icon: const Icon(
                  Icons.fullscreen_exit_rounded,
                  shadows: _iconShadow,
                ),
                onPressed: () => unawaited(_exitFullscreen()),
              ),
            ),
          if (_controlsVisible)
            Positioned(top: 24, right: 24, child: LiveBadge()),
        ],
      ),
    );
  }
}

class _VideoError extends StatelessWidget {
  const _VideoError({
    required this.message,
    required this.onRetry,
    required this.label,
    this.detail,
  });

  final String message;
  final String? detail;
  final VoidCallback onRetry;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black87,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (detail != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  detail!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(label)),
          ],
        ),
      ),
    );
  }
}

/// Pílula translúcida com blur, como no protótipo do player.
class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(9999),
      child: BackdropFilter(
        // Spec: backdrop-blur-md (σ12); σ8 foi o valor inicial.
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          // Spec: bg-surface-container-high/85 nas pílulas de vídeo.
          color: color ?? colors.surfaceContainerHigh.withValues(alpha: 0.85),
          child: child,
        ),
      ),
    );
  }
}
