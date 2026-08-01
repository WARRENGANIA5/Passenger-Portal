enum TripStatus { pending, confirmed, ongoing, completed, cancelled }

extension TripStatusX on TripStatus {
  String get label {
    switch (this) {
      case TripStatus.pending:
        return 'Pending';
      case TripStatus.confirmed:
        return 'Confirmed';
      case TripStatus.ongoing:
        return 'Ongoing';
      case TripStatus.completed:
        return 'Completed';
      case TripStatus.cancelled:
        return 'Cancelled';
    }
  }
}

enum VehicleType { sedan, van, bus }

extension VehicleTypeX on VehicleType {
  String get label {
    switch (this) {
      case VehicleType.sedan:
        return 'Sedan';
      case VehicleType.van:
        return 'Van';
      case VehicleType.bus:
        return 'Bus';
    }
  }
}

class TripRequest {
  const TripRequest({
    required this.id,
    required this.pickup,
    required this.dropoff,
    required this.scheduledAt,
    required this.passengerCount,
    required this.vehicleType,
    required this.createdAt,
    this.notes = '',
    this.status = TripStatus.pending,
  });

  final String id;
  final String pickup;
  final String dropoff;
  final DateTime scheduledAt;
  final int passengerCount;
  final VehicleType vehicleType;
  final String notes;
  final TripStatus status;
  final DateTime createdAt;

  TripRequest copyWith({TripStatus? status}) {
    return TripRequest(
      id: id,
      pickup: pickup,
      dropoff: dropoff,
      scheduledAt: scheduledAt,
      passengerCount: passengerCount,
      vehicleType: vehicleType,
      notes: notes,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
