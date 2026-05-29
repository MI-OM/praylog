import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/providers.dart';
import '../screens/auth/auth_screen.dart';
import '../screens/home/home_shell.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/prayers/prayer_detail_screen.dart';

final routerKey = GlobalKey<NavigatorState>();

// ─── Route names ──────────────────────────────────────────────────────────────
class Routes {
  static const auth         = '/auth';
  static const home         = '/';
  static const onboarding   = '/onboarding';
  static const prayerDetail = '/prayer/:id';
  static const testimony   = '/testimony/:id';
}

// ─── Router provider ──────────────────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final userProfile = ref.watch(currentUserProfileProvider);

  return GoRouter(
    navigatorKey: routerKey,
    initialLocation: Routes.home,
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      final isAuthLoading = authState.isLoading;
      final isProfileLoading = userProfile.isLoading;
      final isOnboarded = userProfile.asData?.value?.hasOnboarded ?? false;
      final goingToAuth = state.matchedLocation == Routes.auth;
      final goingToOnboarding = state.matchedLocation == Routes.onboarding;

      if (isAuthLoading || isProfileLoading) return null;
      if (!isLoggedIn && !goingToAuth) return Routes.auth;
      if (isLoggedIn && goingToAuth) return Routes.home;
      if (isLoggedIn && !isOnboarded && !goingToOnboarding) return Routes.onboarding;
      if (isLoggedIn && isOnboarded && goingToOnboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.auth,
        builder: (_, __) => const AuthScreen(),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (_, __) => const HomeShell(),
        routes: [
          // Shareable deep-link into a prayer / testimony
          GoRoute(
            path: 'prayer/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return _PrayerDetailLoader(id: id);
            },
          ),
        ],
      ),
    ],

    // Error page
    errorBuilder: (_, state) => Scaffold(
      backgroundColor: const Color(0xFF0D0F1A),
      body: Center(
        child: Text(
          'Page not found\n${state.error}',
          style: const TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
});

// ─── Deep link loader ─────────────────────────────────────────────────────────
class _PrayerDetailLoader extends ConsumerWidget {
  final String id;
  const _PrayerDetailLoader({required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: ref.read(prayerServiceProvider).getPrayer(id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0F1A),
            body: Center(child: CircularProgressIndicator(color: Color(0xFFC9A84C))),
          );
        }
        if (snapshot.data == null) {
          return Scaffold(
            backgroundColor: const Color(0xFF0D0F1A),
            body: Center(
              child: Text('Prayer not found', style: TextStyle(color: Colors.white70)),
            ),
          );
        }
        return PrayerDetailScreen(prayer: snapshot.data!);
      },
    );
  }
}
