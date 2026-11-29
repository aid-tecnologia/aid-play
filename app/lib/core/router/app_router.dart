import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/catalog/presentation/channel_details_screen.dart';
import '../../features/catalog/presentation/channel_list_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/player/presentation/player_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../shared/widgets/app_placeholder_screen.dart';
import '../navigation/main_shell.dart';

/// Navegação declarativa da Fase 2 (GoRouter).
GoRouter createAppRouter({String initialLocation = '/splash'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/sign-in',
        builder: (context, _) => AppPlaceholderScreen(
          title: AppLocalizations.of(context)!.signIn,
          icon: Icons.login_rounded,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (_, _) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (_, _) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/channel/:channelId',
        builder: (_, state) =>
            ChannelDetailsScreen(channelId: state.pathParameters['channelId']!),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/player/:channelId',
        builder: (_, state) =>
            PlayerScreen(channelId: state.pathParameters['channelId']!),
      ),
      GoRoute(
        path: '/category/:categoryId',
        builder: (_, state) =>
            ChannelListScreen(category: state.pathParameters['categoryId']),
      ),
      GoRoute(
        path: '/country/:countryCode',
        builder: (_, state) =>
            ChannelListScreen(country: state.pathParameters['countryCode']),
      ),
    ],
  );
}

final appRouterProvider = Provider<GoRouter>((ref) => createAppRouter());
