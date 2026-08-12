import 'package:latlong2/latlong.dart';

import 'trip_request.dart';

// Guimaras-area center — used as `position`'s fallback (instead of literal
// (0,0), the middle of the Gulf of Guinea) whenever a vehicle has no real
// GPS fix yet, so any map that centers on `position` without checking
// `hasLocation` still lands somewhere sane rather than off the coast of
// Africa.
const LatLng _fallbackPosition = LatLng(10.6423, 122.5760);

enum VehicleStatus { enRoute, inTransit }

extension VehicleStatusX on VehicleStatus {
  String get label {
    switch (this) {
      case VehicleStatus.enRoute:
        return 'En Route to Pickup';
      case VehicleStatus.inTransit:
        return 'In Transit';
    }
  }
}

/// Vehicles have no "en route vs in transit" concept of their own in
/// Firestore (Admin's Fleet Management only tracks Operational/Offline) —
/// what the passenger actually cares about is *this trip's* progress: the
/// vehicle is still coming to pick them up until the trip goes Ongoing,
/// then it's in transit to the destination. Deriving it here (instead of
/// baking a fixed value into `Vehicle.fromFirestore`) is what makes the
/// status pill on Dashboard/Track Vehicle actually change as the trip
/// progresses instead of being permanently stuck on one value.
VehicleStatus vehicleStatusForTrip(TripStatus? tripStatus) =>
    tripStatus == TripStatus.ongoing ? VehicleStatus.inTransit : VehicleStatus.enRoute;

class Vehicle {
  const Vehicle({
    required this.id,
    required this.plateNumber,
    required this.model,
    required this.driverName,
    required this.position,
    this.hasLocation = true,
    this.speedKph,
    this.etaMinutes,
    this.routeCoordinates = const [],
    this.capacity,
  });

  factory Vehicle.fromFirestore(String docId, Map<String, dynamic> data) {
    final driver = (data['driver'] as String?) ?? '';
    final lat = data['lat'] as num?;
    final lng = data['lng'] as num?;
    return Vehicle(
      id: docId,
      plateNumber: (data['plateNumber'] as String?) ?? '',
      model: (data['model'] as String?) ?? '',
      driverName: driver.isEmpty ? 'Driver' : driver,
      // A vehicle Admin hasn't assigned a real GPS fix for yet (or one whose
      // location was deliberately cleared in Fleet Management) has no
      // `lat`/`lng` at all — defaulting the *position* to (0,0) in that case
      // previously still drew a marker in the Gulf of Guinea and centered
      // the map there, which is what made Track Vehicle/the Dashboard
      // preview look broken. `hasLocation` lets callers show a placeholder
      // instead of a nonsense pin.
      position: (lat != null && lng != null) ? LatLng(lat.toDouble(), lng.toDouble()) : _fallbackPosition,
      hasLocation: lat != null && lng != null,
      speedKph: (data['speedKph'] as num?)?.toDouble(),
      etaMinutes: (data['etaMinutes'] as num?)?.round(),
      routeCoordinates: ((data['routeCoordinates'] as List<dynamic>?) ?? [])
          .map((p) => LatLng(
                ((p as Map<String, dynamic>)['lat'] as num).toDouble(),
                (p['lng'] as num).toDouble(),
              ))
          .toList(),
      capacity: (data['capacity'] as num?)?.round(),
    );
  }

  final String id;
  final String plateNumber;
  final String model;
  final String driverName;
  final LatLng position;
  final bool hasLocation;
  final double? speedKph;
  final int? etaMinutes;
  final List<LatLng> routeCoordinates;
  final int? capacity;

  Vehicle copyWith({
    LatLng? position,
    double? speedKph,
    int? etaMinutes,
    List<LatLng>? routeCoordinates,
  }) {
    return Vehicle(
      id: id,
      plateNumber: plateNumber,
      model: model,
      driverName: driverName,
      position: position ?? this.position,
      hasLocation: hasLocation,
      speedKph: speedKph ?? this.speedKph,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      routeCoordinates: routeCoordinates ?? this.routeCoordinates,
      capacity: capacity,
    );
  }
}
