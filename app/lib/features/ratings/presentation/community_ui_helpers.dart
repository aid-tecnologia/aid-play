import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/rating_providers.dart';

/// Mostra o aviso amigável e abre `/sign-in` quando não há sessão.
///
/// Retorna `false` quando a ação deve ser abortada.
bool ensureCommunityLogin(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
) {
  if (ref.read(currentUserIdProvider) != null) return true;
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(l10n.loginRequired)));
  GoRouter.maybeOf(context)?.go('/sign-in');
  return false;
}
