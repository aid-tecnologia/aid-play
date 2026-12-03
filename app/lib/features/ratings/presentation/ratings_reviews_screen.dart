import 'package:aid_play/features/comments/data/comment_providers.dart';
import 'package:aid_play/features/comments/domain/comment.dart';
import 'package:aid_play/features/comments/presentation/comments_section.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_widgets.dart';
import '../data/rating_providers.dart';
import 'community_time.dart';
import 'rate_review_modal.dart';
import 'star_row.dart';

/// Tela "Ratings & Reviews" do protótipo: média, distribuição, avaliações e
/// feed de comentários. Rotas e tema continuam pertencendo ao app principal.
class RatingsReviewsScreen extends ConsumerStatefulWidget {
  const RatingsReviewsScreen({
    super.key,
    required this.channelId,
    this.channelName,
    this.channelLogo,
  });

  final String channelId;
  final String? channelName;
  final String? channelLogo;

  @override
  ConsumerState<RatingsReviewsScreen> createState() =>
      _RatingsReviewsScreenState();
}

enum _RatingSort { all, highest, lowest, recent }

class _RatingsReviewsScreenState extends ConsumerState<RatingsReviewsScreen> {
  _RatingSort _sort = _RatingSort.all;
  int _quickScore = 0;

  Future<void> _openModal({Rating? rating, int initialScore = 0}) async {
    await RateReviewModal.show<void>(
      context,
      channelId: widget.channelId,
      rating: rating,
      initialScore: initialScore,
      channelName: widget.channelName,
      channelLogo: widget.channelLogo,
      channelMeta:
          ref
              .read(channelDetailsProvider(widget.channelId))
              .value
              ?.metaLine,
      onSaved: () {
        ref.invalidate(ratingsStreamProvider(widget.channelId));
        ref.invalidate(commentsStreamProvider(widget.channelId));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ratings = ref.watch(ratingsStreamProvider(widget.channelId));
    final comments = ref.watch(commentsStreamProvider(widget.channelId));
    final currentUserId = ref.watch(currentUserIdProvider);
    // A rota não repassa nome/logo; resolve pelo catálogo quando ausentes.
    final catalogChannel = ref.watch(channelDetailsProvider(widget.channelId));
    final channelName = widget.channelName ?? catalogChannel.value?.name;
    final channelLogo = widget.channelLogo ?? catalogChannel.value?.logo;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarLogo(),
        title: Text(l10n.viewerRatings),
        centerTitle: true,
      ),
      body: ratings.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: l10n.errorGeneric,
          onRetry: () =>
              ref.invalidate(ratingsStreamProvider(widget.channelId)),
        ),
        data: (items) {
          final summary = RatingSummary.fromRatings(items);
          final sorted = List<Rating>.from(items)
            ..sort(
              (a, b) => switch (_sort) {
                _RatingSort.highest => b.score.compareTo(a.score),
                _RatingSort.lowest => a.score.compareTo(b.score),
                _ => b.createdAt.compareTo(a.createdAt),
              },
            );
          final ownRating = items
              .where((rating) => rating.userId == currentUserId)
              .cast<Rating?>()
              .firstOrNull;
          final commentsByUser = <String, Comment>{
            for (final comment in comments.value ?? const <Comment>[])
              comment.userId: comment,
          };

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                  children: [
                    if (channelName != null)
                      _ChannelIdentity(
                        name: channelName,
                        logo: channelLogo,
                        average: summary.formattedAverage,
                        count: summary.count,
                        l10n: l10n,
                      ),
                    _ScoreBento(summary: summary, l10n: l10n),
                    if (summary.count > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.thumb_up_alt_rounded,
                                size: 18,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${((summary.percentage(4) + summary.percentage(5)) * 100).round()}% ${l10n.recommend}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openModal(rating: ownRating),
                        icon: const Icon(Icons.edit_note_rounded),
                        label: Text(l10n.writeReview),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Pills de aspectos do stream (spec "Stream Aspect
                    // Quick Badges"). Informativas — o catálogo não expõe
                    // resolução, então não filtram.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _AspectPill(
                            icon: Icons.hd_outlined,
                            iconColor: Theme.of(
                              context,
                            ).colorScheme.secondary,
                            label: l10n.aspectStreamQuality,
                          ),
                          _AspectPill(
                            icon: Icons.sync_rounded,
                            iconColor: Theme.of(context).colorScheme.primary,
                            label: l10n.aspectAudioSync,
                          ),
                          _AspectPill(
                            icon: Icons.newspaper_rounded,
                            iconColor: Theme.of(context).colorScheme.tertiary,
                            label: l10n.aspectContentNews,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _SortChip(
                            label: '${l10n.all} (${items.length})',
                            selected: _sort == _RatingSort.all,
                            onSelected: () =>
                                setState(() => _sort = _RatingSort.all),
                          ),
                          _SortChip(
                            label: l10n.highestRated,
                            selected: _sort == _RatingSort.highest,
                            onSelected: () =>
                                setState(() => _sort = _RatingSort.highest),
                          ),
                          _SortChip(
                            label: l10n.lowestRating,
                            selected: _sort == _RatingSort.lowest,
                            onSelected: () =>
                                setState(() => _sort = _RatingSort.lowest),
                          ),
                          _SortChip(
                            label: l10n.mostRecent,
                            selected: _sort == _RatingSort.recent,
                            onSelected: () =>
                                setState(() => _sort = _RatingSort.recent),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty)
                      EmptyState(
                        title: l10n.noRatings,
                        message: l10n.emptyMessage,
                        icon: Icons.star_border_rounded,
                        onAction: () => _openModal(),
                        actionLabel: l10n.writeReview,
                      )
                    else ...[
                      for (final rating in sorted)
                        _RatingCard(
                          rating: rating,
                          comment: commentsByUser[rating.userId],
                          isMine: rating.userId == currentUserId,
                          l10n: l10n,
                          onEdit: () => _openModal(rating: rating),
                        ),
                      const SizedBox(height: 20),
                      CommentsSection(channelId: widget.channelId),
                    ],
                  ],
                ),
              ),
              _QuickRateBar(
                score: _quickScore,
                onChanged: (value) => setState(() => _quickScore = value),
                onSubmit: () => _openModal(initialScore: _quickScore),
                l10n: l10n,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChannelIdentity extends StatelessWidget {
  const _ChannelIdentity({
    required this.name,
    required this.logo,
    required this.average,
    required this.count,
    required this.l10n,
  });

  final String name;
  final String? logo;
  final String average;
  final int count;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: (logo ?? '').isEmpty
                ? Icon(Icons.live_tv_rounded, color: colors.primary)
                : Image.network(
                    logo!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.live_tv_rounded, color: colors.primary),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$count ${l10n.ratingCount}',
                  style: TextStyle(fontSize: 12, color: colors.outline),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.star_rate_rounded, size: 16, color: colors.tertiary),
                const SizedBox(width: 4),
                Text(
                  average,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBento extends StatelessWidget {
  const _ScoreBento({required this.summary, required this.l10n});

  final RatingSummary summary;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Column(
              children: [
                Text(
                  summary.formattedAverage,
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StarRow(score: summary.average.round(), size: 20),
                const SizedBox(height: 4),
                Text(
                  l10n.averageRating,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                for (var score = 5; score >= 1; score--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Text('$score', style: textTheme.bodySmall),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: summary.percentage(score),
                            minHeight: 8,
                            backgroundColor: colors.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colors.primaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${(summary.percentage(score) * 100).round()}%',
                            textAlign: TextAlign.end,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.outline,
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
    );
  }
}

/// Pill informativa de aspecto do stream (spec "Stream Aspect Quick
/// Badges"): ícone colorido + rótulo, sobre surface-container-high.
class _AspectPill extends StatelessWidget {
  const _AspectPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(label, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({
    required this.rating,
    required this.comment,
    required this.isMine,
    required this.l10n,
    required this.onEdit,
  });

  final Rating rating;
  final Comment? comment;
  final bool isMine;
  final AppLocalizations l10n;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final name = rating.authorName.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.surfaceContainerHighest,
                child: Text(initial, style: textTheme.titleSmall),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name.isEmpty ? l10n.noAccount : name,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isMine) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              l10n.yourRating,
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      communityRelativeTime(rating.createdAt, l10n),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              StarRow(score: rating.score, size: 16),
            ],
          ),
          if (comment != null && comment!.content.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(comment!.content, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.thumb_up_off_alt_rounded,
                size: 15,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.helpful,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (isMine) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(l10n.editComment),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickRateBar extends StatelessWidget {
  const _QuickRateBar({
    required this.score,
    required this.onChanged,
    required this.onSubmit,
    required this.l10n,
  });

  final int score;
  final ValueChanged<int> onChanged;
  final VoidCallback onSubmit;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.rateChannel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                StarRow(score: score, size: 20, onChanged: onChanged),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onSubmit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: Text(l10n.submit),
          ),
        ],
      ),
    );
  }
}
