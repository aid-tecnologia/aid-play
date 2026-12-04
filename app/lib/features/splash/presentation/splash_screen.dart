import 'dart:async';
import 'dart:ui' as ui;

import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/storage_providers.dart';
import '../../../shared/utils/app_version.dart';
import '../../../shared/widgets/app_logo.dart';

/// Splash fiel ao protótipo `aid_play_splash_screen`.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _statusTimer;
  int _statusIndex = 0;

  @override
  void initState() {
    super.initState();
    _statusTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _statusIndex = (_statusIndex + 1) % 4);
    });
    _navigate();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  Future<void> _navigate() async {
    final onboarding = await ref.read(onboardingRepositoryProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    context.go(onboarding.isCompleted() ? '/' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.primaryContainer.withValues(alpha: 0.22),
              colors.surface,
            ],
          ),
        ),
        child: Stack(
          children: [
            const _AmbientGlows(),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: colors.primaryContainer.withValues(
                                alpha: 0.45,
                              ),
                              blurRadius: 36,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: const AppLogo(size: 108, fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: colors.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        l10n.appName,
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          l10n.badgePro,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: colors.onSecondaryContainer),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.tagline,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _FeatureChip(
                        label: l10n.chipUltraHd,
                        icon: Icons.hd_rounded,
                      ),
                      _FeatureChip(
                        label: l10n.chipZeroLag,
                        icon: Icons.bolt_rounded,
                      ),
                      _FeatureChip(
                        label: l10n.chipSmartEpg,
                        icon: Icons.tune_rounded,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colors.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                [
                                  l10n.syncingEpg,
                                  l10n.syncing,
                                  l10n.loading,
                                  l10n.syncComplete,
                                ][_statusIndex],
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 6,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.28, end: 1),
                            duration: const Duration(milliseconds: 1400),
                            curve: Curves.easeOut,
                            builder: (context, value, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(9999),
                              child: Stack(
                                children: [
                                  Container(
                                    color: colors.surfaceContainerHighest,
                                  ),
                                  FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: value,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            colors.primaryContainer,
                                            colors.secondaryContainer,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FutureBuilder<String>(
                                future: AppVersion.load(),
                                builder: (context, snapshot) => Text(
                                  l10n.versionLabel(snapshot.data ?? 'v'),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontSize: 11, color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}

/// Quatro auras desfocadas do protótipo, atrás do conteúdo do splash.
class _AmbientGlows extends StatelessWidget {
  const _AmbientGlows();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Stack(
        children: [
          _glow(
            top: -90,
            left: -70,
            size: 260,
            color: colors.primaryContainer.withValues(alpha: 0.26),
          ),
          _glow(
            top: 80,
            right: -110,
            size: 300,
            color: colors.secondaryContainer.withValues(alpha: 0.16),
          ),
          _glow(
            bottom: 120,
            left: -120,
            size: 280,
            color: colors.tertiaryContainer.withValues(alpha: 0.14),
          ),
          _glow(
            bottom: -100,
            right: -60,
            size: 320,
            color: colors.primaryContainer.withValues(alpha: 0.18),
          ),
        ],
      ),
    );
  }

  static Widget _glow({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 52, sigmaY: 52),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
