import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/trip_request.dart';

/// In-memory trip request store. Swap for a Firestore-backed repository
/// once a Firebase project is wired up.
class TripService extends ChangeNotifier {
  TripService() {
    final now = DateTime.now();
    _trips.addAll([
      TripRequest(
        id: _uuid.v4(),
        pickup: 'GSU Main Campus',
        dropoff: 'GSU Baterna Campus',
        scheduledAt: now.add(const Duration(hours: 3)),
        passengerCount: 2,
        vehicleType: VehicleType.van,
        notes: 'Faculty meeting at Baterna Campus',
        status: TripStatus.confirmed,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      TripRequest(
        id: _uuid.v4(),
        pickup: 'GSU Mosqueda Campus',
        dropoff: 'GSU Main Campus',
        scheduledAt: now.subtract(const Duration(days: 2)),
        passengerCount: 1,
        vehicleType: VehicleType.sedan,
        status: TripStatus.completed,
        createdAt: now.subtract(const Duration(days: 2, hours: 1)),
      ),
      TripRequest(
        id: _uuid.v4(),
        pickup: 'GSU Baterna Campus',
        dropoff: 'GSU Mosqueda Campus',
        scheduledAt: now.subtract(const Duration(days: 5)),
        passengerCount: 4,
        vehicleType: VehicleType.van,
        status: TripStatus.cancelled,
        createdAt: now.subtract(const Duration(days: 5, hours: 1)),
      ),
    ]);
  }

  static const _uuid = Uuid();
  final List<TripRequest> _trips = [];

  List<TripRequest> get trips => List.unmodifiable(_trips..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  TripRequest? get nextUpcomingTrip {
    final upcoming = _trips.where(
      (t) => t.status == TripStatus.confirmed || t.status == TripStatus.ongoing,
    ).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  TripRequest submit({
    required String pickup,
    required String dropoff,
    required DateTime scheduledAt,
    required int passengerCount,
    required VehicleType vehicleType,
    String notes = '',
  }) {
    final trip = TripRequest(
      id: _uuid.v4(),
      pickup: pickup,
      dropoff: dropoff,
      scheduledAt: scheduledAt,
      passengerCount: passengerCount,
      vehicleType: vehicleType,
      notes: notes,
      createdAt: DateTime.now(),
    );
    _trips.add(trip);
    notifyListeners();
    return trip;
  }

  void cancel(String tripId) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index == -1) return;
    _trips[index] = _trips[index].copyWith(status: TripStatus.cancelled);
    notifyListeners();
  }
}
