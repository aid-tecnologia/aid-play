import 'package:aid_play/core/preferences/preferences_providers.dart';
import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/features/comments/data/comment_providers.dart';
import 'package:aid_play/features/comments/domain/comment.dart';
import 'package:aid_play/features/favorites/data/favorites_providers.dart';
import 'package:aid_play/features/history/data/history_providers.dart';
import 'package:aid_play/features/ratings/data/rating_providers.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/utils/app_version.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Perfil local (Fase 4) — conta e comunidade entram na Fase 5.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const _lowLatencyKey = 'settings_low_latency';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoritesStreamProvider);
    final history = ref.watch(historyStreamProvider);
    final preferences = ref.watch(appPreferencesProvider);
    final auth = ref.watch(authStateProvider);
    final user = auth.value;

    final favoriteCount = favorites.value?.length ?? 0;
    final historyCount = history.value?.length ?? 0;
    final lowLatency = preferences.value?.getBool(_lowLatencyKey) ?? true;
    final myRatings = ref.watch(myRatingsProvider).value ?? const <Rating>[];
    final myComments = ref.watch(myCommentsProvider).value ?? const <Comment>[];
    final ownReview = myComments.firstOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarLogo(),
        title: Text(l10n.profile),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/explore'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const CircleAvatar(
                            radius: 36,
                            child: Icon(Icons.person_rounded, size: 40),
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: CircleAvatar(
                              radius: 13,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: Icon(
                                Icons.photo_camera_rounded,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    user?.displayName ?? 'AID Viewer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                ),
                                if (user?.emailVerified ?? false) ...[
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? l10n.syncedLocally,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.syncActive,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .secondary,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          l10n.proMember,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/settings'),
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          label: Text(l10n.editProfile),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: l10n.shareProfile,
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(
                            text:
                                '${l10n.appName}: ${user?.displayName ?? 'AID Viewer'}',
                          ),
                        ),
                        icon: const Icon(Icons.share_outlined),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _Stat(label: l10n.favoritesCountLabel, value: '$favoriteCount'),
                const SizedBox(width: 8),
                _Stat(label: l10n.rated, value: '${myRatings.length}'),
                const SizedBox(width: 8),
                _Stat(label: l10n.reviews, value: '${myComments.length}'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.communityActivity,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.star_border_rounded,
              title: l10n.rated,
              subtitle: ownReview?.content ?? l10n.ratingSoon,
              onTap: ownReview == null
                  ? () => context.push('/settings')
                  : () =>
                        context.push('/channel/${ownReview.channelId}/reviews'),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.streamPlayback,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.hd_rounded,
              title: l10n.defaultQuality,
              subtitle: l10n.qualityAuto,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SwitchListTile(
              secondary: const Icon(Icons.bolt_rounded),
              title: Text(l10n.lowLatency),
              subtitle: Text('$historyCount ${l10n.channelsWatched}'),
              value: lowLatency,
              onChanged: (value) async {
                final prefs = await ref.read(appPreferencesProvider.future);
                await prefs.setBool(_lowLatencyKey, value);
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.subtitles_outlined,
              title: l10n.audioSubtitles,
              subtitle: l10n.audioSubtitlesSubtitle,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.accountSync,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.cloud_sync_rounded,
              title: l10n.cloudSync,
              subtitle: l10n.syncActive,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.workspace_premium_outlined,
              title: l10n.manageSubscription,
              subtitle: l10n.proPlanAnnualActive,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.myLists,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.list_alt_rounded,
              title: l10n.myLists,
              subtitle: l10n.createList,
              onTap: () => context.push('/lists'),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.general,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.notifications_none_rounded,
              title: l10n.notificationPreferences,
              subtitle: l10n.notificationPreferencesSubtitle,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.settings_outlined,
              title: l10n.settings,
              subtitle: l10n.appearanceTheme,
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _InfoCard(
              icon: Icons.info_outline_rounded,
              title: l10n.aboutLegal,
              subtitle: l10n.aboutSubtitle(
                ref.watch(appVersionProvider).value ?? 'v',
              ),
              onTap: () => context.push('/settings'),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () async {
                if (user != null) {
                  await ref.read(authRepositoryProvider).signOut();
                }
                if (context.mounted) context.go('/sign-in');
              },
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.signOut),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: colors.surfaceContainer,
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
