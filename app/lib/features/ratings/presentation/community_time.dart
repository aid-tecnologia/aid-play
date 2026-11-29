import 'package:aid_play/l10n/app_localizations.dart';

/// Tempo relativo curto usado nos cards da comunidade, somente com ARB.
String communityRelativeTime(DateTime dateTime, AppLocalizations l10n) {
  final difference = DateTime.now().toUtc().difference(dateTime.toUtc());
  if (difference.inMinutes < 1) return l10n.today;
  if (difference.inHours < 1) return l10n.minutesAgo(difference.inMinutes);
  if (difference.inDays < 1) return l10n.hoursAgo(difference.inHours);
  if (difference.inDays < 7) return l10n.thisWeek;
  return l10n.earlier;
}
