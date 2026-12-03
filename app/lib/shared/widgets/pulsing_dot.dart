import 'package:material_ui/material_ui.dart';

/// Ponto que "respira" continuamente (spec: `animate-pulse`).
///
/// Usado no [LiveBadge] e na pílula LIVE do player. Stateful por causa do
/// controller, mas invisível para quem consome.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, this.size = 6, this.color});

  final double size;

  /// Cor do ponto; por padrão usa `onSecondary` (par do [LiveBadge]).
  final Color? color;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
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
    final color = widget.color ?? Theme.of(context).colorScheme.onSecondary;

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
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
