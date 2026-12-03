import 'package:aid_play/features/comments/data/comment_providers.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/blurred_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/rating_providers.dart';
import '../domain/community_exceptions.dart';
import 'community_ui_helpers.dart';
import 'star_row.dart';

/// Bottom sheet "Rate & Review Channel" do protótipo
/// `aid_play_rate_review_modal`: 1–5 estrelas + comentário opcional.
///
/// A avaliação e o comentário são registros separados; enviar os dois mantém
/// `Rating` imutável e permite editar/excluir o comentário depois.
/// Abre sobre o fundo escurecido e borrado do protótipo.
class RateReviewModal extends ConsumerStatefulWidget {
  const RateReviewModal({
    super.key,
    required this.channelId,
    this.rating,
    this.initialScore = 0,
    this.channelName,
    this.channelLogo,
    this.channelMeta,
    this.onSaved,
  });

  final String channelId;
  final Rating? rating;
  final int initialScore;
  final String? channelName;
  final String? channelLogo;

  /// Linha secundária do banner do canal (ex.: "UK • general").
  final String? channelMeta;
  final VoidCallback? onSaved;

  /// Atalho para abrir o modal como bottom sheet.
  static Future<T?> show<T>(
    BuildContext context, {
    required String channelId,
    Rating? rating,
    int initialScore = 0,
    String? channelName,
    String? channelLogo,
    String? channelMeta,
    VoidCallback? onSaved,
  }) {
    return showBlurredBottomSheet<T>(
      context,
      builder: (_) => RateReviewModal(
        channelId: channelId,
        rating: rating,
        initialScore: initialScore,
        channelName: channelName,
        channelLogo: channelLogo,
        channelMeta: channelMeta,
        onSaved: onSaved,
      ),
    );
  }

  @override
  ConsumerState<RateReviewModal> createState() => _RateReviewModalState();
}

class _RateReviewModalState extends ConsumerState<RateReviewModal> {
  late int _score;
  late final TextEditingController _commentController;
  bool _saving = false;
  final Set<String> _tags = <String>{};
  bool _diagnostics = true;

  String _sentiment(AppLocalizations l10n) => switch (_score) {
    1 => l10n.sentimentPoor,
    2 => l10n.sentimentNeedsImprovement,
    3 => l10n.sentimentAverage,
    4 => l10n.sentimentGreat,
    _ => l10n.sentimentExcellent,
  };

  @override
  void initState() {
    super.initState();
    _score = widget.rating?.score ?? widget.initialScore;
    _commentController = TextEditingController();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    if (_score < 1) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(l10n.yourRating)));
      return;
    }
    if (!ensureCommunityLogin(context, ref, l10n)) return;

    setState(() => _saving = true);
    try {
      final isUpdate = widget.rating != null;
      await ref
          .read(ratingRepositoryProvider)
          .upsert(channelId: widget.channelId, score: _score);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(isUpdate ? l10n.ratingUpdated : l10n.ratingSaved),
          ),
        );
      }

      final text = _commentController.text.trim();
      if (text.isNotEmpty) {
        await ref
            .read(commentRepositoryProvider)
            .create(channelId: widget.channelId, content: text);
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text(l10n.commentPosted)));
        }
      }

      widget.onSaved?.call();
      ref.invalidate(ratingsStreamProvider(widget.channelId));
      ref.invalidate(commentsStreamProvider(widget.channelId));
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on CommunityAuthException catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.loginRequired)));
        GoRouter.maybeOf(context)?.go('/sign-in');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pílula de arraste do protótipo (w-12 h-1.5 outline-variant/60).
                Center(
                  child: Container(
                    width: 48,
                    height: 6,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: colors.outlineVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.star_rate_rounded, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.writeReview,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.clear,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                if (widget.channelName != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: (widget.channelLogo ?? '').isEmpty
                              ? Icon(
                                  Icons.live_tv_rounded,
                                  color: colors.primary,
                                )
                              : Image.network(
                                  widget.channelLogo!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.live_tv_rounded,
                                    color: colors.primary,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.channelName!,
                                style: textTheme.titleMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if ((widget.channelMeta ?? '').isNotEmpty)
                                Text(
                                  widget.channelMeta!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.yourRating,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                      StarRow(
                        score: _score,
                        size: 36,
                        spacing: 8,
                        glow: true,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _score = value),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _score == 0 ? '' : '$_score/5',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                      if (_score > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.sentiment_satisfied_alt_rounded,
                                  size: 16,
                                  color: colors.secondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _sentiment(l10n),
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.streamHighlights,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      l10n.tapToTag,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final tag in [
                      (l10n.tagHighBitrate, 'bitrate'),
                      (l10n.tagNoBuffering, 'buffering'),
                      (l10n.tagAudioSync, 'sync'),
                      (l10n.tagEpg, 'epg'),
                      (l10n.tagFastLoading, 'loading'),
                      (l10n.tagReliableAudio, 'audio'),
                    ])
                      FilterChip(
                        label: Text(tag.$1),
                        selected: _tags.contains(tag.$2),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _tags.add(tag.$2);
                          } else {
                            _tags.remove(tag.$2);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(l10n.yourReview, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _commentController,
                  enabled: !_saving,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: l10n.commentHint,
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  child: SwitchListTile(
                    value: _diagnostics,
                    onChanged: (value) => setState(() => _diagnostics = value),
                    title: Text(
                      l10n.includeDiagnostics,
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      l10n.diagnosticsBody,
                      style: textTheme.bodySmall,
                    ),
                    secondary: Icon(
                      Icons.memory_rounded,
                      color: colors.primary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: Text(l10n.clear),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      // Glow roxo do protótipo: shadow-[0_4px_20px_...0.35].
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: colors.primaryContainer.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _submit,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(l10n.submit),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Footer de diretrizes do protótipo (shield + link).
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: colors.outline,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: l10n.reviewPublicNotice,
                          children: [
                            const TextSpan(text: ' '),
                            TextSpan(
                              text: l10n.communityGuidelines,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: '.'),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
