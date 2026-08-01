import 'package:flutter/foundation.dart';

import '../models/seat.dart';

/// Seat map + passenger manifest for the currently assigned vehicle.
class ManifestService extends ChangeNotifier {
  ManifestService() {
    _seats.addAll(_buildInitialSeats());
  }

  static const int rows = 4;
  static const int columns = 3;

  final List<Seat> _seats = [];
  String? _selectedSeatId;

  List<Seat> get seats => List.unmodifiable(_seats);
  String? get selectedSeatId => _selectedSeatId;

  List<Seat> get manifest =>
      _seats.where((s) => s.passengerName != null).toList()
        ..sort((a, b) => a.label.compareTo(b.label));

  int get availableCount => _seats.where((s) => s.status == SeatStatus.available).length;
  int get occupiedCount => _seats.where((s) => s.status == SeatStatus.occupied).length;
  int get totalCount => _seats.length;

  void selectSeat(String seatId) {
    final seat = _seats.firstWhere((s) => s.id == seatId);
    if (seat.status == SeatStatus.occupied || seat.status == SeatStatus.reserved) {
      return;
    }
    if (_selectedSeatId == seatId) {
      _selectedSeatId = null;
    } else {
      _selectedSeatId = seatId;
    }
    notifyListeners();
  }

  void confirmSelection(String passengerName) {
    if (_selectedSeatId == null) return;
    final index = _seats.indexWhere((s) => s.id == _selectedSeatId);
    if (index == -1) return;
    _seats[index] = _seats[index].copyWith(
      status: SeatStatus.occupied,
      passengerName: passengerName,
    );
    _selectedSeatId = null;
    notifyListeners();
  }

  List<Seat> _buildInitialSeats() {
    final labels = <String>[];
    final occupiedLabels = <String, String>{
      '1A': 'Warren Gania',
      '1C': 'Maria Santos',
      '2B': 'Louie Ferrer',
      '3A': 'Angel Dizon',
    };
    final reservedLabels = {'4C'};

    final generated = <Seat>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final rowLabel = r + 1;
        final colLabel = String.fromCharCode('A'.codeUnitAt(0) + c);
        final label = '$rowLabel$colLabel';
        labels.add(label);
        SeatStatus status = SeatStatus.available;
        String? passenger;
        if (occupiedLabels.containsKey(label)) {
          status = SeatStatus.occupied;
          passenger = occupiedLabels[label];
        } else if (reservedLabels.contains(label)) {
          status = SeatStatus.reserved;
        }
        generated.add(Seat(
          id: 'seat-$label',
          label: label,
          row: r,
          column: c,
          status: status,
          passengerName: passenger,
        ));
      }
    }
    return generated;
  }
}
