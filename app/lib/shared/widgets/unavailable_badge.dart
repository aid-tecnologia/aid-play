import 'package:aid_play/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Pílula que identifica canais sem fonte reproduzível no momento.
///
/// O status é recalculado pelo app a cada sincronização do relatório de saúde
/// (ADR-002): quando uma fonte volta a funcionar, o selo desaparece sozinho.
class UnavailableBadge extends StatelessWidget {
  const UnavailableBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTextStyle(
      style: TextStyle(
        color: colors.onSurfaceVariant,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        height: 14 / 10,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 12,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(AppLocalizations.of(context)!.noStreamBadge),
          ],
        ),
      ),
    );
  }
}
