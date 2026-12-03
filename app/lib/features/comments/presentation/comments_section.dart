import 'package:aid_play/features/ratings/data/rating_providers.dart';
import 'package:aid_play/features/ratings/presentation/community_time.dart';
import 'package:aid_play/features/ratings/presentation/community_ui_helpers.dart';
import 'package:aid_play/features/ratings/presentation/star_row.dart';
import 'package:aid_play/features/reports/domain/report.dart';
import 'package:aid_play/features/reports/presentation/report_dialog.dart';
import 'package:aid_play/features/moderation/data/moderation_repository.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/state_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/comment_providers.dart';
import '../domain/comment.dart';

/// Feed da comunidade com publicação, edição/exclusão próprias e denúncia.
class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection({super.key, required this.channelId});

  final String channelId;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;
  bool _composerOpen = false;
  int _composerScore = 0;

  /// Composer inline do protótipo `aid_play_channel_details`: estrelas +
  /// comentário, publicado de uma vez (nota e comentário são registros
  /// separados, como no `RateReviewModal`).
  Future<void> _postReview() async {
    final l10n = AppLocalizations.of(context)!;
    final text = _controller.text.trim();
    if (_composerScore < 1 && text.isEmpty) return;
    if (!ensureCommunityLogin(context, ref, l10n)) return;

    setState(() => _sending = true);
    try {
      if (_composerScore >= 1) {
        await ref
            .read(ratingRepositoryProvider)
            .upsert(channelId: widget.channelId, score: _composerScore);
        ref.invalidate(ratingsStreamProvider(widget.channelId));
      }
      if (text.isNotEmpty) {
        await ref
            .read(commentRepositoryProvider)
            .create(channelId: widget.channelId, content: text);
        ref.invalidate(commentsStreamProvider(widget.channelId));
      }
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.commentPosted)));
        setState(() {
          _composerOpen = false;
          _composerScore = 0;
          _controller.clear();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final text = _controller.text.trim();
    if (text.isEmpty || !ensureCommunityLogin(context, ref, l10n)) return;

    setState(() => _sending = true);
    try {
      await ref
          .read(commentRepositoryProvider)
          .create(channelId: widget.channelId, content: text);
      _controller.clear();
      ref.invalidate(commentsStreamProvider(widget.channelId));
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.commentPosted)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(Comment comment) async {
    final l10n = AppLocalizations.of(context)!;
    final editor = TextEditingController(text: comment.content);
    final newText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.editComment),
        content: TextField(
          controller: editor,
          maxLines: 4,
          maxLength: 500,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.commentHint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.clear),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(editor.text),
            child: Text(l10n.submit),
          ),
        ],
      ),
    );
    editor.dispose();
    if (newText == null || !mounted) return;

    final text = newText.trim();
    if (text.isEmpty || text == comment.content) return;

    try {
      await ref
          .read(commentRepositoryProvider)
          .update(id: comment.id, content: text);
      ref.invalidate(commentsStreamProvider(widget.channelId));
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.commentUpdated)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    }
  }

  Future<void> _delete(Comment comment) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(commentRepositoryProvider).delete(comment.id);
      ref.invalidate(commentsStreamProvider(widget.channelId));
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.commentDeleted)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
      }
    }
  }

  void _report(Comment comment) {
    ReportDialog.show(
      context,
      targetType: ReportTargetTypes.comment,
      targetId: comment.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final comments = ref.watch(commentsStreamProvider(widget.channelId));
    final currentUserId = ref.watch(currentUserIdProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.communityReviews,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Pill "Write a Review" do protótipo: abre o composer inline.
            Material(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(999),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _composerOpen = !_composerOpen),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.writeReview,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_composerOpen) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.yourRating, style: textTheme.titleSmall),
                    StarRow(
                      score: _composerScore,
                      size: 22,
                      spacing: 2,
                      onChanged: _sending
                          ? null
                          : (value) =>
                                setState(() => _composerScore = value),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _controller,
                  enabled: !_sending,
                  maxLines: 2,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: l10n.commentHint,
                    filled: true,
                    fillColor: colors.surfaceContainerLow,
                    counterText: '',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _sending
                          ? null
                          : () => setState(() => _composerOpen = false),
                      child: Text(l10n.clear),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _sending ? null : _postReview,
                      child: Text(l10n.postReview),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !_sending,
                  maxLines: 1,
                  maxLength: 500,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: l10n.commentHint,
                    counterText: '',
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.addComment,
                color: colors.primary,
                onPressed: _sending ? null : _add,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        comments.when(
          loading: () =>
              const Padding(padding: EdgeInsets.all(24), child: LoadingState()),
          error: (error, _) => ErrorState(
            message: l10n.errorGeneric,
            onRetry: () =>
                ref.invalidate(commentsStreamProvider(widget.channelId)),
          ),
          data: (items) {
            if (items.isEmpty) {
              return EmptyState(
                title: l10n.noComments,
                message: l10n.emptyMessage,
                icon: Icons.chat_bubble_outline_rounded,
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final comment = items[index];
                final isMine = currentUserId == comment.userId;
                return _CommentCard(
                  comment: comment,
                  isMine: isMine,
                  onEdit: isMine ? () => _edit(comment) : null,
                  onDelete: isMine ? () => _delete(comment) : null,
                  onReport: () => _report(comment),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _CommentCard extends ConsumerWidget {
  const _CommentCard({
    required this.comment,
    required this.isMine,
    required this.onEdit,
    required this.onDelete,
    required this.onReport,
  });

  final Comment comment;
  final bool isMine;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final name = comment.authorName.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();

    return Container(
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
                    Text(
                      name.isEmpty ? l10n.noAccount : name,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      communityRelativeTime(comment.createdAt, l10n),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.report,
                color: colors.error,
                icon: const Icon(Icons.flag_outlined, size: 18),
                onPressed: onReport,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(comment.content, style: textTheme.bodyMedium),
          if (isMine) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: l10n.editComment,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: l10n.deleteComment,
                  color: colors.error,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
          if (isAdmin) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  l10n.moderation,
                  style: textTheme.labelLarge?.copyWith(color: colors.error),
                ),
                IconButton(
                  tooltip: comment.status == CommentStatus.visible
                      ? l10n.hideComment
                      : l10n.showComment,
                  icon: Icon(
                    comment.status == CommentStatus.visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                  ),
                  onPressed: () async {
                    final repository = ref.read(moderationRepositoryProvider);
                    final next = comment.status == CommentStatus.visible
                        ? 'hidden'
                        : 'visible';
                    try {
                      await repository.setCommentStatus(comment.id, next);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l10n.adminOnly)));
                      }
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
