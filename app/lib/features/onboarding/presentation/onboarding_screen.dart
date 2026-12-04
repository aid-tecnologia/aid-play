import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/storage_providers.dart';
import '../../../shared/widgets/back_guard.dart';

/// Onboarding de 3 páginas fiel ao protótipo `aid_play_onboarding`.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  Future<void> _finish() async {
    final onboarding = await ref.read(onboardingRepositoryProvider.future);
    await onboarding.complete();
    if (!mounted) return;
    context.go('/');
  }

  void _next() {
    if (_page == 2) {
      _finish();
      return;
    }
    _goTo(_page + 1);
  }

  void _goTo(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final pillars = [
      (l10n.onboarding1Title, l10n.onboarding1Body, l10n.pillar01),
      (l10n.onboarding2Title, l10n.onboarding2Body, l10n.pillar02),
      (l10n.onboarding3Title, l10n.onboarding3Body, l10n.pillar03),
    ];

    return BackGuard(
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF44DDBC),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.appName.toUpperCase(),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: colors.onSecondaryContainer),
                ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: _finish, child: Text(l10n.skip))],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemCount: pillars.length,
                    itemBuilder: (context, index) {
                      final item = pillars[index];
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _HeroCollage(
                              l10n: l10n,
                              colors: colors,
                              index: index,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              item.$3,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: colors.primary,
                                    letterSpacing: 1,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              item.$1,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              item.$2,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pillars.length,
                    (index) => Semantics(
                      button: true,
                      label: '${index + 1}',
                      child: GestureDetector(
                        key: Key('onboarding-dot-$index'),
                        onTap: () => _goTo(index),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          width: index == _page ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: index == _page
                                ? colors.primary
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.primaryContainer,
                          colors.secondaryContainer,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('onboarding-continue'),
                        onTap: _next,
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _page == pillars.length - 1
                                    ? l10n.getStarted
                                    : l10n.continueLabel,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: colors.onPrimaryContainer,
                                    ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward_rounded,
                                color: colors.onPrimaryContainer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${l10n.alreadyAccount} ',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => context.go('/sign-in'),
                      child: Text(l10n.signIn),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCollage extends StatelessWidget {
  const _HeroCollage({
    required this.l10n,
    required this.colors,
    required this.index,
  });

  final AppLocalizations l10n;
  final ColorScheme colors;
  final int index;

  @override
  Widget build(BuildContext context) {
    // Cada slide do protótipo tem a própria composição visual.
    final cards = switch (index) {
      0 => [
        (
          Icons.sports_soccer_rounded,
          l10n.sample1,
          l10n.live,
          colors.secondary,
        ),
        (
          Icons.movie_rounded,
          l10n.sample2,
          '4K UHD',
          colors.surfaceContainerHighest,
        ),
      ],
      1 => [
        (
          Icons.bolt_rounded,
          l10n.lowLatency,
          l10n.chipZeroLag,
          colors.secondary,
        ),
        (
          Icons.sync_rounded,
          l10n.quickSwitch,
          l10n.chipUltraHd,
          colors.primaryContainer,
        ),
      ],
      _ => [
        (
          Icons.star_rounded,
          l10n.communityReviews,
          '4.9 / 5.0',
          colors.tertiaryContainer,
        ),
        (
          Icons.cloud_sync_rounded,
          l10n.cloudSync,
          l10n.verified,
          colors.secondaryContainer,
        ),
      ],
    };
    final floater = switch (index) {
      0 => (Icons.public_rounded, l10n.sample3, colors.secondary),
      1 => (Icons.speed_rounded, l10n.bufferSize, colors.primary),
      _ => (Icons.reviews_rounded, l10n.ratingCount, colors.tertiary),
    };

    return Container(
      height: 210,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            colors.primaryContainer.withValues(alpha: 0.28),
            colors.secondaryContainer.withValues(alpha: 0.12),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 24,
            left: 16,
            right: 16,
            child: _SampleCard(
              icon: cards[0].$1,
              title: cards[0].$2,
              badge: cards[0].$3,
              badgeColor: cards[0].$4,
            ),
          ),
          Positioned(
            top: 88,
            left: 32,
            right: 32,
            child: _SampleCard(
              icon: cards[1].$1,
              title: cards[1].$2,
              badge: cards[1].$3,
              badgeColor: cards[1].$4,
            ),
          ),
          Positioned(
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (index == 2)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var star = 0; star < 5; star++)
                          Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: colors.tertiary,
                          ),
                      ],
                    )
                  else
                    Icon(floater.$1, size: 16, color: floater.$3),
                  const SizedBox(width: 8),
                  Text(
                    floater.$2,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({
    required this.icon,
    required this.title,
    required this.badge,
    required this.badgeColor,
  });

  final IconData icon;
  final String title;
  final String badge;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Text(
              badge,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: 11, color: colors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
