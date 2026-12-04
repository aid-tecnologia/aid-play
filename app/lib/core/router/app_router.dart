import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/email_verification_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/catalog/presentation/channel_list_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/lists/presentation/list_detail_screen.dart';
import '../../features/lists/presentation/lists_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/player/presentation/player_screen.dart';
import '../../features/ratings/presentation/ratings_reviews_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../navigation/main_shell.dart';

/// Navegação declarativa da Fase 2 (GoRouter).
GoRouter createAppRouter({String initialLocation = '/splash'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(path: '/sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, _) => const EmailVerificationScreen(),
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
      // Tela única de canal: player + detalhes (ADR-011).
      GoRoute(
        path: '/channel/:channelId',
        builder: (_, state) => PlayerScreen(
          key: ValueKey('channel-${state.pathParameters['channelId']}'),
          channelId: state.pathParameters['channelId']!,
        ),
      ),
      GoRoute(path: '/lists', builder: (_, _) => const ListsScreen()),
      GoRoute(
        path: '/lists/:playlistId',
        builder: (_, state) =>
            ListDetailScreen(playlistId: state.pathParameters['playlistId']!),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/channel/:channelId/reviews',
        builder: (_, state) =>
            RatingsReviewsScreen(channelId: state.pathParameters['channelId']!),
      ),
      // Deep-links antigos do player continuam válidos (ADR-011).
      GoRoute(
        path: '/player/:channelId',
        redirect: (_, state) => '/channel/${state.pathParameters['channelId']}',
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
