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
          children: [_PulsingDot(), SizedBox(width: 6), Text('LIVE')],
        ),
      ),
    );
  }
}

/// Ponto que "respira" continuamente. Mantém [LiveBadge] stateless.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSecondary;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: 1 - _controller.value * 0.35,
        child: Transform.scale(
          scale: 1 + _controller.value * 0.35,
          child: child,
        ),
      ),
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
