import 'package:material_ui/material_ui.dart';

/// Fileira de 5 estrelas. Sem [onChanged] é somente leitura (cards/média);
/// com [onChanged] vira seletor usado no modal e na barra rápida.
///
/// [glow] replica o brilho das estrelas selecionadas do protótipo
/// (`drop-shadow-[0_0_12px_rgba(255,183,129,0.45)]`); use só onde o spec
/// pede, como no `RateReviewModal`.
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.score,
    this.size = 18,
    this.onChanged,
    this.spacing = 0,
    this.glow = false,
  });

  final int score;
  final double size;
  final ValueChanged<int>? onChanged;
  final double spacing;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final glowShadows = glow
        ? [
            Shadow(
              color: colors.tertiary.withValues(alpha: 0.45),
              blurRadius: 12,
            ),
          ]
        : null;

    Icon star(bool filled) => Icon(
      filled ? Icons.star_rate_rounded : Icons.star_border_rounded,
      size: size,
      color: filled ? colors.tertiary : colors.outlineVariant,
      shadows: filled ? glowShadows : null,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var value = 1; value <= 5; value++) ...[
          if (value > 1) SizedBox(width: spacing),
          if (onChanged == null)
            star(value <= score)
          else
            Semantics(
              button: true,
              label: '$value/5',
              child: IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: BoxConstraints(
                  minWidth: size + 8,
                  minHeight: size + 8,
                ),
                onPressed: () => onChanged!(value),
                icon: star(value <= score),
              ),
            ),
        ],
      ],
    );
  }
}
