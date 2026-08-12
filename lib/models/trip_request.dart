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

  /// Combines the Admin's approval field (`status`: Pending/Approved/Rejected)
  /// with the Driver app's execution field (`tripState`: Assigned/Ongoing/
  /// Completed/Cancelled) into one passenger-facing status.
  static TripStatus fromFirestoreFields({required String? status, required String? tripState}) {
    if (status == 'Rejected') return TripStatus.cancelled;
    if (tripState == 'Cancelled') return TripStatus.cancelled;
    if (tripState == 'Completed') return TripStatus.completed;
    if (tripState == 'Ongoing') return TripStatus.ongoing;
    if (status == 'Approved') return TripStatus.confirmed;
    return TripStatus.pending;
  }
}

class TripRequest {
  const TripRequest({
    required this.id,
    required this.pickup,
    required this.dropoff,
    required this.scheduledAt,
    required this.passengerCount,
    required this.createdAt,
    this.assignedVehicleType = '',
    this.assignedVehiclePlate = '',
    this.assignedVehicleModel = '',
    this.assignedDriverName = '',
    this.vehicleID = '',
    this.department = '',
    this.notes = '',
    this.requisitionerName = '',
    this.positionDesignation = '',
    this.contactNumber = '',
    this.status = TripStatus.pending,
  });

  factory TripRequest.fromFirestore(String docId, Map<String, dynamic> data) {
    DateTime parseDate(dynamic raw) {
      if (raw is String && raw.isNotEmpty) {
        return DateTime.tryParse(raw) ?? DateTime.now();
      }
      return DateTime.now();
    }

    DateTime parseScheduledAt(dynamic dateRaw, dynamic timeRaw) {
      final date = parseDate(dateRaw);
      if (timeRaw is String && timeRaw.contains(':')) {
        final parts = timeRaw.split(':');
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour != null && minute != null) {
          return DateTime(date.year, date.month, date.day, hour, minute);
        }
      }
      return date;
    }

    return TripRequest(
      id: docId,
      pickup: (data['origin'] as String?) ?? '',
      dropoff: (data['destination'] as String?) ?? '',
      scheduledAt: parseScheduledAt(data['date'], data['time']),
      passengerCount: (data['passengers'] as num?)?.toInt() ?? 1,
      // These only get filled in once Admin approves the request and
      // assigns a real vehicle/driver in Requisition & Approval.
      assignedVehicleType: (data['vehicleType'] as String?) ?? '',
      assignedVehiclePlate: (data['assignedVehiclePlate'] as String?) ?? '',
      assignedVehicleModel: (data['assignedVehicleModel'] as String?) ?? '',
      assignedDriverName: (data['assignedDriverName'] as String?) ?? '',
      vehicleID: (data['vehicleID'] as String?) ?? '',
      department: (data['department'] as String?) ?? '',
      notes: (data['purpose'] as String?) ?? '',
      requisitionerName: (data['requisitionerName'] as String?) ?? '',
      positionDesignation: (data['positionDesignation'] as String?) ?? '',
      contactNumber: (data['contactNumber'] as String?) ?? '',
      status: TripStatusX.fromFirestoreFields(
        status: data['status'] as String?,
        tripState: data['tripState'] as String?,
      ),
      // Older/Admin-created docs have no `submittedAt` — fall back to the
      // scheduled date so they still sort/parse instead of erroring.
      createdAt: parseDate(data['submittedAt'] ?? data['date']),
    );
  }

  final String id;
  final String pickup;
  final String dropoff;
  final DateTime scheduledAt;
  final int passengerCount;
  final String assignedVehicleType;
  final String assignedVehiclePlate;
  final String assignedVehicleModel;
  final String assignedDriverName;
  final String vehicleID;
  final String department;
  final String notes;
  final String requisitionerName;
  final String positionDesignation;
  final String contactNumber;
  final TripStatus status;
  final DateTime createdAt;

  TripRequest copyWith({TripStatus? status}) {
    return TripRequest(
      id: id,
      pickup: pickup,
      dropoff: dropoff,
      scheduledAt: scheduledAt,
      passengerCount: passengerCount,
      assignedVehicleType: assignedVehicleType,
      assignedVehiclePlate: assignedVehiclePlate,
      assignedVehicleModel: assignedVehicleModel,
      assignedDriverName: assignedDriverName,
      vehicleID: vehicleID,
      department: department,
      notes: notes,
      requisitionerName: requisitionerName,
      positionDesignation: positionDesignation,
      contactNumber: contactNumber,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
