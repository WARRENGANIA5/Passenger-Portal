import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/vehicle.dart';

/// Simulates a live vehicle feed so the Track Vehicle page has something to
/// render without a real dispatch backend. Replace `_advance` with a
/// Firestore stream listener once live GPS data is available.
class VehicleService extends ChangeNotifier {
  VehicleService() {
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _advance());
  }

  // A rough loop of waypoints around Guimaras Island (in the vicinity of the
  // Main, Baterna, and Mosqueda campuses) used purely for the demo
  // animation; not meant to represent an exact real route.
  static const List<LatLng> _route = [
    LatLng(10.6423, 122.5760),
    LatLng(10.6512, 122.5834),
    LatLng(10.6588, 122.5901),
    LatLng(10.6650, 122.5978),
    LatLng(10.6707, 122.6042),
    LatLng(10.6590, 122.5910),
  ];

  int _routeIndex = 0;
  final Random _random = Random();
  late final Timer _timer;

  Vehicle _vehicle = Vehicle(
    id: 'veh-204',
    plateNumber: 'GSU 204',
    model: 'GSU Fleet Shuttle — Toyota Hiace GL Grandia',
    driverName: 'Ramon Dela Cruz',
    driverPhone: '+63 918 555 2210',
    driverRating: 4.9,
    position: _route.first,
    headingDegrees: 0,
    speedKph: 32,
    etaMinutes: 12,
    status: VehicleStatus.enRoute,
  );

  Vehicle get vehicle => _vehicle;

  List<LatLng> get routePreview => _route;

  void _advance() {
    final nextIndex = (_routeIndex + 1) % _route.length;
    final from = _route[_routeIndex];
    final to = _route[nextIndex];
    _routeIndex = nextIndex;

    final newEta = max(1, _vehicle.etaMinutes - (1 + _random.nextInt(2)));
    final newSpeed = 24 + _random.nextInt(20);

    VehicleStatus status = _vehicle.status;
    if (newEta <= 2) {
      status = VehicleStatus.arriving;
    } else if (newEta <= 6) {
      status = VehicleStatus.inTransit;
    } else {
      status = VehicleStatus.enRoute;
    }

    _vehicle = _vehicle.copyWith(
      position: to,
      headingDegrees: _bearing(from, to),
      speedKph: newSpeed.toDouble(),
      etaMinutes: newEta == 1 ? 12 : newEta,
      status: status,
    );
    notifyListeners();
  }

  double _bearing(LatLng from, LatLng to) {
    final dLon = (to.longitude - from.longitude) * pi / 180;
    final lat1 = from.latitude * pi / 180;
    final lat2 = to.latitude * pi / 180;
    final y = sin(dLon) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);
    return (atan2(y, x) * 180 / pi + 360) % 360;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
