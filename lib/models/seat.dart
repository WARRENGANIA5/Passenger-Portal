enum SeatStatus { available, occupied, reserved }

class Seat {
  const Seat({
    required this.id,
    required this.label,
    required this.row,
    required this.column,
    this.status = SeatStatus.available,
    this.passengerName,
    this.docId,
  });

  final String id;
  final String label;
  final int row;
  final int column;
  final SeatStatus status;
  final String? passengerName;

  /// Firestore document id of the `passengers` record occupying this seat,
  /// so it can be edited or removed. Null when the seat has no passenger.
  final String? docId;

  Seat copyWith({SeatStatus? status, String? passengerName, String? docId}) {
    return Seat(
      id: id,
      label: label,
      row: row,
      column: column,
      status: status ?? this.status,
      passengerName: passengerName ?? this.passengerName,
      docId: docId ?? this.docId,
    );
  }
}
