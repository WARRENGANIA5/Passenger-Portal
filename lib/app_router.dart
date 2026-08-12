import 'package:go_router/go_router.dart';

import 'pages/auth/login_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/chat/chat_page.dart';
import 'pages/dashboard/dashboard_page.dart';
import 'pages/legal/privacy_policy_page.dart';
import 'pages/legal/terms_page.dart';
import 'pages/manifest/passenger_manifest_page.dart';
import 'pages/notifications/notifications_page.dart';
import 'pages/profile/profile_page.dart';
import 'pages/tracking/track_vehicle_page.dart';
import 'pages/trip/submit_trip_request_page.dart';
import 'services/auth_service.dart';
import 'widgets/app_shell.dart';

GoRouter buildRouter(AuthService authService) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authService,
    redirect: (context, state) {
      final loggedIn = authService.isAuthenticated;
      final authEntryPoint = state.matchedLocation == '/login' || state.matchedLocation == '/register';
      final publicRoute = authEntryPoint || state.matchedLocation == '/terms' || state.matchedLocation == '/privacy';

      if (!loggedIn && !publicRoute) return '/login';
      if (loggedIn && authEntryPoint) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterPage()),
      GoRoute(path: '/terms', builder: (context, state) => const TermsPage()),
      GoRoute(path: '/privacy', builder: (context, state) => const PrivacyPolicyPage()),
      GoRoute(path: '/chat', builder: (context, state) => const ChatPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/dashboard', builder: (context, state) => const DashboardPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/trip-request', builder: (context, state) => const SubmitTripRequestPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/track-vehicle', builder: (context, state) => const TrackVehiclePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/manifest', builder: (context, state) => const PassengerManifestPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/notifications', builder: (context, state) => const NotificationsPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (context, state) => const ProfilePage()),
          ]),
        ],
      ),
    ],
  );
}
