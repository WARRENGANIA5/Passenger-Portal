enum SeatStatus { available, occupied, reserved, selected }

class Seat {
  const Seat({
    required this.id,
    required this.label,
    required this.row,
    required this.column,
    this.status = SeatStatus.available,
    this.passengerName,
  });

  final String id;
  final String label;
  final int row;
  final int column;
  final SeatStatus status;
  final String? passengerName;

  Seat copyWith({SeatStatus? status, String? passengerName}) {
    return Seat(
      id: id,
      label: label,
      row: row,
      column: column,
      status: status ?? this.status,
      passengerName: passengerName ?? this.passengerName,
    );
  }
}
