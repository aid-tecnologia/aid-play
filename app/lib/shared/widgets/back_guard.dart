import 'dart:async';

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Diálogo "Sair do app?" reaproveitado pelo shell e pelas telas que ficam
/// fora dele (onboarding e autenticação).
Future<bool> confirmExitApp(BuildContext context) async {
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
  return confirmed ?? false;
}

/// Impede que o voltar do sistema encerre o app sem confirmação nas rotas que
/// não passam pelo `MainShell` (onboarding, login, cadastro, etc.).
///
/// Regra: se houver tela anterior na pilha, volta para ela; senão navega para
/// [fallbackLocation] (o mesmo destino da seta de voltar da tela); se não
/// houver destino, pede confirmação antes de sair.
class BackGuard extends StatelessWidget {
  const BackGuard({super.key, required this.child, this.fallbackLocation});

  final Widget child;

  /// Destino do voltar quando a rota é a base da pilha (ex.: `/sign-in`).
  final String? fallbackLocation;

  Future<void> _handlePop(BuildContext context) async {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final fallback = fallbackLocation;
    if (fallback != null) {
      context.go(fallback);
      return;
    }
    if (await confirmExitApp(context)) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(_handlePop(context));
      },
      child: child,
    );
  }
}
