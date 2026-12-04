import 'package:material_ui/material_ui.dart';

/// Cabeçalho de seção com título `title-lg` e ação opcional.
///
/// A ação usa o token `caption` (12) e o chevron só aparece quando a spec
/// pede. O padding horizontal padrão (16) alinha o título ao início dos
/// cards; telas que já têm padding próprio passam [padding].
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.showActionIcon = true,
    this.showLiveDot = false,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showActionIcon;
  final bool showLiveDot;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final action = actionLabel == null
        ? null
        : onAction != null
        ? TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: colors.primary,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _ActionLabel(
              label: actionLabel!,
              style: textTheme.bodySmall?.copyWith(color: colors.primary),
              showIcon: showActionIcon,
            ),
          )
        : _ActionLabel(
            label: actionLabel!,
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            showIcon: showActionIcon,
          );

    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (showLiveDot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: colors.secondary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(title, style: textTheme.titleLarge)),
          ?action,
        ],
      ),
    );
  }
}

class _ActionLabel extends StatelessWidget {
  const _ActionLabel({
    required this.label,
    required this.style,
    required this.showIcon,
  });

  final String label;
  final TextStyle? style;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: style),
        if (showIcon) ...[
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, size: 16, color: style?.color),
        ],
      ],
    );
  }
}
