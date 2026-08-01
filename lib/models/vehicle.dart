import 'package:latlong2/latlong.dart';

enum VehicleStatus { enRoute, arriving, boarding, inTransit }

extension VehicleStatusX on VehicleStatus {
  String get label {
    switch (this) {
      case VehicleStatus.enRoute:
        return 'En Route to Pickup';
      case VehicleStatus.arriving:
        return 'Arriving Soon';
      case VehicleStatus.boarding:
        return 'Boarding';
      case VehicleStatus.inTransit:
        return 'In Transit';
    }
  }
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.plateNumber,
    required this.model,
    required this.driverName,
    required this.driverPhone,
    required this.driverRating,
    required this.position,
    required this.headingDegrees,
    required this.speedKph,
    required this.etaMinutes,
    required this.status,
  });

  final String id;
  final String plateNumber;
  final String model;
  final String driverName;
  final String driverPhone;
  final double driverRating;
  final LatLng position;
  final double headingDegrees;
  final double speedKph;
  final int etaMinutes;
  final VehicleStatus status;

  Vehicle copyWith({
    LatLng? position,
    double? headingDegrees,
    double? speedKph,
    int? etaMinutes,
    VehicleStatus? status,
  }) {
    return Vehicle(
      id: id,
      plateNumber: plateNumber,
      model: model,
      driverName: driverName,
      driverPhone: driverPhone,
      driverRating: driverRating,
      position: position ?? this.position,
      headingDegrees: headingDegrees ?? this.headingDegrees,
      speedKph: speedKph ?? this.speedKph,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      status: status ?? this.status,
    );
  }
}
