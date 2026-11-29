import 'package:aid_play/features/ratings/domain/community_exceptions.dart';
import 'package:aid_play/features/ratings/presentation/community_ui_helpers.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/report_providers.dart';
import '../domain/report.dart';

/// Diálogo de denúncia com os quatro motivos do protótipo/ARB.
class ReportDialog extends ConsumerStatefulWidget {
  const ReportDialog({
    super.key,
    required this.targetType,
    required this.targetId,
  });

  /// `channel`, `stream`, `comment`... (ver `ReportTargetTypes`).
  final String targetType;
  final String targetId;

  static Future<T?> show<T>(
    BuildContext context, {
    required String targetType,
    required String targetId,
  }) {
    return showDialog<T>(
      context: context,
      builder: (_) => ReportDialog(targetType: targetType, targetId: targetId),
    );
  }

  @override
  ConsumerState<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<ReportDialog> {
  late String _reason;
  final TextEditingController _description = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _reason = ReportReasons.spam;
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  String _reasonLabel(String reason, AppLocalizations l10n) {
    return switch (reason) {
      ReportReasons.spam => l10n.spam,
      ReportReasons.inappropriate => l10n.inappropriate,
      ReportReasons.brokenStream => l10n.brokenStream,
      _ => l10n.other,
    };
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    if (!ensureCommunityLogin(context, ref, l10n)) return;

    setState(() => _sending = true);
    try {
      await ref
          .read(reportRepositoryProvider)
          .create(
            targetType: widget.targetType,
            targetId: widget.targetId,
            reason: _reason,
            description: _description.text.trim().isEmpty
                ? null
                : _description.text.trim(),
          );
      ref.invalidate(reportsStreamProvider);
      ref.invalidate(
        hasReportedProvider((
          targetType: widget.targetType,
          targetId: widget.targetId,
        )),
      );
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.reportSent)));
        Navigator.of(context).maybePop();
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
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.flag_outlined, color: colors.error),
          const SizedBox(width: 12),
          Expanded(child: Text(l10n.reportAbuse)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.reason, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final reason in ReportReasons.values)
                  ChoiceChip(
                    label: Text(_reasonLabel(reason, l10n)),
                    selected: _reason == reason,
                    onSelected: _sending
                        ? null
                        : (selected) {
                            if (selected) setState(() => _reason = reason);
                          },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _description,
              enabled: !_sending,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: l10n.description,
                hintText: l10n.commentHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).maybePop(),
          child: Text(l10n.clear),
        ),
        FilledButton.icon(
          onPressed: _sending ? null : _submit,
          icon: const Icon(Icons.send_rounded, size: 18),
          label: Text(l10n.submit),
        ),
      ],
    );
  }
}
