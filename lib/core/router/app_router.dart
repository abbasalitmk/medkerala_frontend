import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/location/location_provider.dart';
import 'package:medkerala/core/router/routes.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/features/ambulance/presentation/screens/ambulance_screens.dart';
import 'package:medkerala/features/auth/presentation/screens/auth_screens.dart';
import 'package:medkerala/features/blood/presentation/screens/blood_screens.dart';
import 'package:medkerala/features/driver/presentation/screens/driver_screens.dart';
import 'package:medkerala/features/emergency/presentation/screens/emergency_screens.dart';
import 'package:medkerala/features/home/presentation/screens/home_screen.dart';
import 'package:medkerala/features/hospitals/presentation/screens/hospitals_screens.dart';
import 'package:medkerala/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:medkerala/features/onboarding/presentation/screens/onboarding_screens.dart';
import 'package:medkerala/features/profile/presentation/screens/profile_screens.dart';

/// Gives each tab branch its own independent PrimaryScrollController so
/// StatefulShellRoute.indexedStack never attaches multiple ListViews to one controller.
class _TabScrollScope extends StatefulWidget {
  const _TabScrollScope({required this.child});

  final Widget child;

  @override
  State<_TabScrollScope> createState() => _TabScrollScopeState();
}

class _TabScrollScopeState extends State<_TabScrollScope> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PrimaryScrollController(
      controller: _controller,
      child: widget.child,
    );
  }
}

class _CitizenShell extends ConsumerWidget {
  const _CitizenShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
            if (index == 0) {
              ref.read(homeTabVisitTickProvider.notifier).state++;
            }
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.local_hospital_outlined),
              selectedIcon: const Icon(Icons.local_hospital),
              label: l10n.navHospitals,
            ),
            NavigationDestination(
              icon: const Icon(Icons.bloodtype_outlined),
              selectedIcon: const Icon(Icons.bloodtype),
              label: l10n.navBlood,
            ),
            NavigationDestination(
              icon: const Icon(Icons.airport_shuttle_outlined),
              selectedIcon: const Icon(Icons.airport_shuttle),
              label: l10n.navAmbulance,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverShell extends StatelessWidget {
  const _DriverShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.local_shipping_outlined),
              selectedIcon: const Icon(Icons.local_shipping),
              label: l10n.navDriverHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history),
              label: l10n.navDriverTrips,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<SessionState>(sessionProvider, (_, __) {
    refreshNotifier.refresh();
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final path = state.uri.path;
      if (session.requiresUpgrade) {
        return path == AppRoutes.upgrade ? null : AppRoutes.upgrade;
      }

      // Open directly to Home with no splash, onboarding, or confirm screen.
      if (path == AppRoutes.splash || path == AppRoutes.onboarding) {
        return session.isDriver ? AppRoutes.driverHome : AppRoutes.home;
      }

      // Authentication is optional for normal browsing.
      // Only Blood Donor Registration and Driver Mode require a signed-in account.
      final requiresSignedInAccount = path == AppRoutes.donorRegister ||
          path == AppRoutes.driverHome ||
          path == AppRoutes.driverTrips;
      if (requiresSignedInAccount && !session.isSignedInUser) {
        return '${AppRoutes.login}?next=${Uri.encodeComponent(path)}';
      }

      if (session.needsProfileSetup) {
        return path == AppRoutes.profileSetup ? null : AppRoutes.profileSetup;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.upgrade,
        builder: (context, state) => const UpgradeRequiredScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => LoginScreen(
          nextRoute: state.uri.queryParameters['next'],
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => UserRegistrationScreen(
          nextRoute: state.uri.queryParameters['next'],
        ),
      ),
      GoRoute(
        path: AppRoutes.hospitalRegister,
        builder: (context, state) => const HospitalRegistrationScreen(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (context, state) =>
            OtpScreen(phone: (state.extra ?? '').toString()),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            _CitizenShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) =>
                    const _TabScrollScope(child: HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.hospitals,
                builder: (context, state) =>
                    const _TabScrollScope(child: HospitalsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.blood,
                builder: (context, state) =>
                    const _TabScrollScope(child: BloodHubScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ambulance,
                builder: (context, state) =>
                    const _TabScrollScope(child: AmbulanceBookingScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) =>
                    const _TabScrollScope(child: ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            _DriverShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.driverHome,
                builder: (context, state) =>
                    const _TabScrollScope(child: DriverHomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.driverTrips,
                builder: (context, state) =>
                    const _TabScrollScope(child: DriverTripsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/driver/profile',
                builder: (context, state) =>
                    const _TabScrollScope(child: ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.hospitalDetail,
        builder: (context, state) => HospitalDetailScreen(
          hospitalId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.bloodRequestNew,
        builder: (context, state) => const BloodRequestFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.bloodRequestDetail,
        builder: (context, state) => BloodRequestDetailScreen(
          requestId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.donorRegister,
        builder: (context, state) => const DonorRegistrationScreen(),
      ),
      GoRoute(
        path: AppRoutes.ambulanceTrip,
        builder: (context, state) => TripTrackingScreen(
          tripId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.emergency,
        builder: (context, state) => const EmergencyGuideScreen(),
      ),
      GoRoute(
        path: AppRoutes.firstAidDetail,
        builder: (context, state) => FirstAidDetailScreen(
          code: state.pathParameters['code'] ?? 'OTHER',
        ),
      ),
      GoRoute(
        path: AppRoutes.sosTrigger,
        builder: (context, state) => SosTriggerScreen(
          initialCode: state.uri.queryParameters['type'],
        ),
      ),
      GoRoute(
        path: AppRoutes.sosActive,
        builder: (context, state) => SosActiveScreen(
          sosId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyContacts,
        builder: (context, state) => const EmergencyContactsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutDisclaimerScreen(),
      ),
    ],
  );
});
