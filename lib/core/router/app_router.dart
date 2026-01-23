import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/swipe/screens/swipe_screen.dart';
import '../../features/stats/screens/stats_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/purchase/screens/remove_ads_screen.dart';
import '../providers/auth_provider.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final onboardingProvider = Provider.of<OnboardingProvider>(context, listen: false);
      final hasSeenOnboarding = onboardingProvider.hasSeenOnboarding;
      
      final isOnOnboarding = state.matchedLocation == '/onboarding';
      
      // If hasn't seen onboarding, redirect to onboarding
      if (!hasSeenOnboarding && !isOnOnboarding) {
        return '/onboarding';
      }
      
      // If has seen onboarding and on onboarding screen, redirect to home
      if (hasSeenOnboarding && isOnOnboarding) {
        return '/';
      }
      
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SwipeScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/stats',
        builder: (context, state) => const StatsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/remove-ads',
        builder: (context, state) => const RemoveAdsScreen(),
      ),
    ],
  );
}

