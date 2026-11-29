import 'package:material_ui/material_ui.dart';

/// Fileira de 5 estrelas. Sem [onChanged] é somente leitura (cards/média);
/// com [onChanged] vira seletor usado no modal e na barra rápida.
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.score,
    this.size = 18,
    this.onChanged,
    this.spacing = 0,
  });

  final int score;
  final double size;
  final ValueChanged<int>? onChanged;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var value = 1; value <= 5; value++) ...[
          if (value > 1) SizedBox(width: spacing),
          if (onChanged == null)
            Icon(
              value <= score
                  ? Icons.star_rate_rounded
                  : Icons.star_border_rounded,
              size: size,
              color: value <= score ? colors.tertiary : colors.outlineVariant,
            )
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
                icon: Icon(
                  value <= score
                      ? Icons.star_rate_rounded
                      : Icons.star_border_rounded,
                  size: size,
                  color: value <= score
                      ? colors.tertiary
                      : colors.outlineVariant,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
