import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_router.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'services/location_service.dart';
import 'services/manifest_service.dart';
import 'services/notification_service.dart';
import 'services/traffic_alert_service.dart';
import 'services/trip_service.dart';
import 'services/vehicle_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const PassengerPortalApp());
}

class PassengerPortalApp extends StatelessWidget {
  const PassengerPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProxyProvider<AuthService, TripService>(
          create: (_) => TripService(),
          update: (_, auth, trips) => trips!..attachUser(auth.currentUser?.id),
        ),
        ChangeNotifierProxyProvider<TripService, VehicleService>(
          create: (_) => VehicleService(),
          update: (_, trips, vehicles) => vehicles!..attachVehicle(trips.nextUpcomingTrip?.vehicleID),
        ),
        // Chat thread for the passenger's current confirmed trip — same
        // "attach whatever's active" pattern as VehicleService above.
        ChangeNotifierProxyProvider<TripService, ChatService>(
          create: (_) => ChatService(),
          update: (_, trips, chat) => chat!..attachTrip(trips.nextUpcomingTrip?.id),
        ),
        ChangeNotifierProxyProvider2<TripService, VehicleService, ManifestService>(
          create: (_) => ManifestService(),
          update: (_, trips, vehicles, manifest) => manifest!..attachTrip(
            trips.tripForBoarding?.id,
            trips.tripForBoarding?.department ?? '',
            vehicles.vehicle.capacity,
            trips.tripForBoarding?.passengerCount,
          ),
        ),
        // Read-only mirror of Admin's GIS Monitoring Traffic Alerts.
        ChangeNotifierProvider(create: (_) => TrafficAlertService()),
        // Derives real notifications from trip status changes, the assigned
        // vehicle's ETA, new chat messages from the driver, and new traffic
        // alerts — the trip/vehicle ones are gated by the signed-in
        // passenger's "Trip status updates" preference (see
        // AppUser.notifyTripUpdates, set on the Profile page); messages and
        // traffic alerts always notify regardless of that preference.
        ChangeNotifierProxyProvider5<AuthService, TripService, VehicleService, ChatService, TrafficAlertService,
            NotificationService>(
          create: (_) => NotificationService(),
          update: (_, auth, trips, vehicles, chat, trafficAlerts, notifications) {
            final tripUpdatesEnabled = auth.currentUser?.notifyTripUpdates ?? true;
            notifications!.syncTrips(trips.trips, enabled: tripUpdatesEnabled);
            final trip = trips.nextUpcomingTrip;
            notifications.syncVehicleEta(
              vehicleTag: (trip != null && trip.vehicleID.isNotEmpty) ? trip.vehicleID : null,
              plateNumber: vehicles.vehicle.plateNumber,
              etaMinutes: vehicles.vehicle.etaMinutes,
              enabled: tripUpdatesEnabled,
            );
            notifications.syncChatMessages(chat.tripId, chat.messages, auth.currentUser?.id);
            notifications.syncTrafficAlerts(trafficAlerts.alerts);
            return notifications;
          },
        ),
        // Shared across the app (Dashboard's location preview + the full
        // Track Vehicle page) so there's only ever one browser geolocation
        // watch running, instead of each page starting its own.
        ChangeNotifierProvider(create: (_) => LocationService()..start()),
      ],
      child: const _AppRouterProvider(),
    );
  }
}

class _AppRouterProvider extends StatefulWidget {
  const _AppRouterProvider();

  @override
  State<_AppRouterProvider> createState() => _AppRouterProviderState();
}

class _AppRouterProviderState extends State<_AppRouterProvider> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(context.read<AuthService>());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GSU Transportation & Fleet Management — Passenger Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }
}
