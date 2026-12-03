import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Rota de bottom sheet com scrim escurecido **e borrado**, como nos
/// protótipos (`bg-surface-container-lowest/70 backdrop-blur-md` em
/// `aid_play_create_list` e no fundo do `aid_play_rate_review_modal`).
///
/// `showModalBottomSheet` não permite personalizar o scrim, então a rota é
/// montada à mão: [BackdropFilter] σ12 + [ColorScheme.surfaceContainerLowest]
/// a 70%, com fade, e o conteúdo deslizando de baixo. Toque no scrim fecha.
///
/// Nota: em aparelhos antigos (API 28) o [BackdropFilter] chegou a borrar a
/// tela inteira na nav translúcida (`9b3a50a`); aqui o efeito fica confinado
/// à rota do sheet, que some por completo ao fechar.
Future<T?> showBlurredBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, _) => _BlurredScrimPage(
        animation: animation,
        child: builder(context),
      ),
    ),
  );
}

class _BlurredScrimPage extends StatelessWidget {
  const _BlurredScrimPage({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Scrim: desfoque σ12 + escurecimento, com fade na transição.
          Positioned.fill(
            child: FadeTransition(
              opacity: curved,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: ColoredBox(
                  color: colors.surfaceContainerLowest.withValues(
                    alpha: 0.70,
                  ),
                ),
              ),
            ),
          ),
          // Toque fora do sheet fecha (comportamento do scrim padrão).
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(curved),
              child: SafeArea(top: false, child: child),
            ),
          ),
        ],
      ),
    );
  }
}
