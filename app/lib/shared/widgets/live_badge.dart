import 'package:aid_play/shared/widgets/pulsing_dot.dart';
import 'package:material_ui/material_ui.dart';

/// Pílula teal "LIVE" com ponto pulsante, exibida sobre logos e capas.
///
/// As cores vêm do [ColorScheme] do tema (ADR-009): `secondary` (#44ddbc)
/// para o fundo e `onSecondary` para o texto e o ponto.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTextStyle(
      style: TextStyle(
        color: colors.onSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.22,
        height: 14 / 11,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.secondary,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [PulsingDot(), SizedBox(width: 6), Text('LIVE')],
        ),
      ),
    );
  }
}
