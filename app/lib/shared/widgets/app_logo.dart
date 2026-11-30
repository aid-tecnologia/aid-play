import 'package:material_ui/material_ui.dart';

/// Logo do AID Play (`specs/logo.jpeg`) usado nos cabeçalhos e no splash.
///
/// Mantém o asset centralizado para que a marca não seja trocada por ícones
/// genéricos em telas diferentes.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32, this.fit = BoxFit.contain});

  final double size;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.jpeg',
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (_, _, _) => Icon(
        Icons.play_arrow_rounded,
        size: size * 0.6,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

/// `leading` pronto para AppBars que seguem o protótipo com a marca à esquerda.
class AppBarLogo extends StatelessWidget {
  const AppBarLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: AppLogo(size: size),
      ),
    );
  }
}
