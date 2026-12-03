import 'dart:async';

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Navegação inferior com as 5 abas do plano.
///
/// O botão voltar: dentro do app sempre retorna à tela anterior (as
/// navegações de conteúdo usam `push`); de outra aba, volta para a home;
/// na home, pede confirmação antes de fechar o app.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop) return;
    final shell = widget.shell;

    // "Voltar até a home": de outra aba, volta para a home (mantém estado).
    if (shell.currentIndex != 0) {
      shell.goBranch(0, initialLocation: false);
      return;
    }

    // Na home, confirmar antes de fechar o app.
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.exitAppTitle),
        content: Text(l10n.exitAppMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.exitAppConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final shell = widget.shell;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) =>
          unawaited(_handlePop(didPop, result)),
      child: Scaffold(
        body: shell,
        // Nav translúcida. BackdropFilter foi removido: em API 28 ele borrava
        // o conteúdo inteiro por causa da camada de backdrop da bottom bar.
        bottomNavigationBar: NavigationBar(
          backgroundColor: colors.surface.withValues(alpha: 0.94),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: l10n.home,
            ),
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore_rounded),
              label: l10n.explore,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border_rounded),
              selectedIcon: const Icon(Icons.favorite_rounded),
              label: l10n.favorites,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_rounded),
              label: l10n.history,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: l10n.profile,
            ),
          ],
        ),
      ),
    );
  }
}
