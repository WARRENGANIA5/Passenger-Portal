import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/vehicle.dart';

/// Read-only live view of the vehicle assigned to the passenger's
/// confirmed trip, sourced from the same `vehicles` Firestore document the
/// Driver app writes `lat`/`lng`, `speedKph`, `etaMinutes`, and
/// `routeCoordinates` to.
class VehicleService extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _vehicleId;

  static const LatLng _fallbackPosition = LatLng(10.6423, 122.5760);

  Vehicle _vehicle = const Vehicle(
    id: '',
    plateNumber: '—',
    model: 'No vehicle assigned yet',
    driverName: 'Driver',
    position: _fallbackPosition,
    hasLocation: false,
  );

  Vehicle get vehicle => _vehicle;

  List<LatLng> get routePreview =>
      _vehicle.routeCoordinates.isNotEmpty ? _vehicle.routeCoordinates : [_vehicle.position];

  void attachVehicle(String? vehicleId) {
    if (vehicleId == _vehicleId) return;
    _vehicleId = vehicleId;
    _sub?.cancel();
    if (vehicleId == null || vehicleId.isEmpty) {
      notifyListeners();
      return;
    }
    // `vehicleId` here is the trip's `vehicleID` field (a human-readable
    // code like "V-001") set by Admin's Fleet dropdown — NOT the vehicle's
    // Firestore document id, which is auto-generated. Every other place in
    // the app (Admin's GIS Monitoring, Passenger Manifest, the Driver app)
    // resolves a vehicle the same way: matching the `vehicleID` field, never
    // `.doc(vehicleId)`. Looking it up by document id here always missed,
    // so the passenger's Dashboard/Track Vehicle screens stayed stuck on the
    // "No vehicle assigned yet" placeholder even for an Approved trip with a
    // real vehicle attached.
    _sub = _db
        .collection('vehicles')
        .where('vehicleID', isEqualTo: vehicleId)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isEmpty) return;
      final doc = snap.docs.first;
      _vehicle = Vehicle.fromFirestore(doc.id, doc.data());
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
