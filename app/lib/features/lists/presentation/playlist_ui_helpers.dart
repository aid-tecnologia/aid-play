import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/playlist_providers.dart';
import '../domain/playlist_repository.dart';

/// Traduz exceções de domínio para texto visível sem detalhes técnicos.
String playlistErrorMessage(Object error, AppLocalizations l10n) {
  if (error is PlaylistAuthException) return l10n.loginRequired;
  return l10n.errorGeneric;
}

/// Snackbar amigável; ausência de sessão abre `/sign-in` quando há router.
void handlePlaylistError(
  BuildContext context,
  Object error,
  AppLocalizations l10n,
) {
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(playlistErrorMessage(error, l10n))));
  if (error is PlaylistAuthException) {
    GoRouter.maybeOf(context)?.go('/sign-in');
  }
}

/// Invalida os providers afetados por uma escrita no repositório.
void invalidatePlaylistData(
  WidgetRef ref, {
  String? playlistId,
  String? channelId,
}) {
  ref.invalidate(playlistsStreamProvider);
  if (playlistId != null) {
    ref.invalidate(playlistChannelsStreamProvider(playlistId));
    ref.invalidate(playlistChannelCountProvider(playlistId));
  }
  if (channelId != null) {
    ref.invalidate(playlistMembershipProvider(channelId));
  }
}
