import 'package:aid_play/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'state_widgets.dart';

/// Tela provisória para abas ainda não implementadas (Favoritos, Histórico,
/// Perfil).
class AppPlaceholderScreen extends StatelessWidget {
  const AppPlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        title: l10n.emptyTitle,
        message: l10n.emptyMessage,
        icon: icon,
      ),
    );
  }
}
