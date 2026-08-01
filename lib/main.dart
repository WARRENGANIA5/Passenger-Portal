import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_router.dart';
import 'services/auth_service.dart';
import 'services/manifest_service.dart';
import 'services/notification_service.dart';
import 'services/trip_service.dart';
import 'services/vehicle_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const PassengerPortalApp());
}

class PassengerPortalApp extends StatelessWidget {
  const PassengerPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => TripService()),
        ChangeNotifierProvider(create: (_) => VehicleService()),
        ChangeNotifierProvider(create: (_) => ManifestService()),
        ChangeNotifierProvider(create: (_) => NotificationService()),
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
