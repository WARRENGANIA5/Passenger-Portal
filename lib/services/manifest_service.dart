import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/seat.dart';

/// Boarding manifest for the passenger's active or most recently requested
/// trip, live from the `passengers` Firestore collection shared with the
/// GSU.Go Admin dashboard. The seat grid itself is a local visual only —
/// Admin's `passengers` schema has no seat/row/column concept, so boarded
/// passengers are mapped onto seat slots in arrival order.
///
/// Grid size follows the assigned vehicle's `capacity` (Admin's Fleet
/// Management "SITTING CAPACITY") once a vehicle has been assigned. Before
/// that, it mirrors the "Estimated Number of Passengers" the passenger
/// entered on the Service Vehicle Request form, so the Seat Map always
/// shows exactly as many seats as were requested. Falls back to
/// [_defaultCapacity] only when neither is known yet.
class ManifestService extends ChangeNotifier {
  static const int columns = 3;
  static const int _defaultCapacity = 12;

  final _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _tripId;
  int _capacity = _defaultCapacity;
  String _department = '';

  List<Seat> _seats = _emptySeats(_defaultCapacity);
  String? _selectedSeatId;

  List<Seat> get seats => List.unmodifiable(_seats);
  String? get selectedSeatId => _selectedSeatId;
  bool get hasActiveTrip => _tripId != null;

  List<Seat> get manifest =>
      _seats.where((s) => s.passengerName != null).toList()
        ..sort((a, b) => a.label.compareTo(b.label));

  int get availableCount => _seats.where((s) => s.status == SeatStatus.available).length;
  int get occupiedCount => _seats.where((s) => s.status == SeatStatus.occupied).length;
  int get totalCount => _seats.length;

  static List<Seat> _emptySeats(int capacity) {
    final generated = <Seat>[];
    outer:
    for (var r = 0; ; r++) {
      for (var c = 0; c < columns; c++) {
        if (generated.length >= capacity) break outer;
        final rowLabel = r + 1;
        final colLabel = String.fromCharCode('A'.codeUnitAt(0) + c);
        final label = '$rowLabel$colLabel';
        generated.add(Seat(id: 'seat-$label', label: label, row: r, column: c));
      }
    }
    return generated;
  }

  /// [vehicleCapacity] is the assigned vehicle's sitting capacity (Fleet
  /// Management's `capacity` field) — takes priority once a vehicle has
  /// actually been assigned to the trip. Until then, [requestedPassengers]
  /// (the "Estimated Number of Passengers" from the Service Vehicle
  /// Request form) sizes the grid instead, so the Seat Map immediately
  /// reflects what was requested. Both null/zero falls back to
  /// [_defaultCapacity] so the grid still renders before a trip exists.
  /// Re-subscribes whenever the trip OR the effective capacity changes.
  void attachTrip(String? tripId, String department, int? vehicleCapacity, int? requestedPassengers) {
    _department = department;
    final effectiveCapacity = (vehicleCapacity != null && vehicleCapacity > 0)
        ? vehicleCapacity
        : (requestedPassengers != null && requestedPassengers > 0)
            ? requestedPassengers
            : _defaultCapacity;
    if (tripId == _tripId && effectiveCapacity == _capacity) return;
    _tripId = tripId;
    _capacity = effectiveCapacity;
    // A seat picked but not yet confirmed belongs to the old trip/grid — if
    // the new capacity is smaller, that id may no longer exist, which
    // crashed the Assign Seat form's `firstWhere` lookup below. Even when it
    // still exists, keeping it selected across a trip switch would highlight
    // the wrong seat for the wrong trip.
    _selectedSeatId = null;
    _sub?.cancel();
    _seats = _emptySeats(_capacity);
    if (tripId == null) {
      notifyListeners();
      return;
    }
    _sub = _db
        .collection('passengers')
        .where('tripID', isEqualTo: tripId)
        .snapshots()
        .listen((snap) {
      final next = _emptySeats(_capacity);
      final unassigned = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

      // Seat the passengers who have a stored seatLabel in their own spot
      // first, so re-snapshots (someone else boarding) never reshuffle a
      // passenger who's already seated. Records the passenger removed a
      // seat from (soft-deleted, see clearSeat) are skipped entirely so
      // they can never be reassigned into a freed seat by the fallback
      // below.
      for (final doc in snap.docs) {
        if (doc.data()['removed'] == true) continue;
        final seatLabel = doc.data()['seatLabel'] as String?;
        final idx = seatLabel == null ? -1 : next.indexWhere((s) => s.label == seatLabel);
        if (idx == -1) {
          unassigned.add(doc);
          continue;
        }
        final name = (doc.data()['name'] as String?) ?? '';
        next[idx] = next[idx].copyWith(status: SeatStatus.occupied, passengerName: name, docId: doc.id);
      }

      // Legacy/seatless records (e.g. added outside this seat picker) fall
      // back to whatever seats remain, in snapshot order.
      var seatCursor = 0;
      for (final doc in unassigned) {
        while (seatCursor < next.length && next[seatCursor].status != SeatStatus.available) {
          seatCursor++;
        }
        if (seatCursor >= next.length) break;
        final name = (doc.data()['name'] as String?) ?? '';
        next[seatCursor] =
            next[seatCursor].copyWith(status: SeatStatus.occupied, passengerName: name, docId: doc.id);
        seatCursor++;
      }

      _seats = next;
      notifyListeners();
    });
  }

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

  /// Returns null on success, or a user-facing reason the save failed.
  Future<String?> confirmSelection(String passengerName) async {
    if (_selectedSeatId == null) return 'No seat selected.';
    if (_tripId == null) {
      return 'You don\'t have a trip yet. Submit a trip request first, then '
          'seats can be assigned to it.';
    }
    final seat = _seats.firstWhere((s) => s.id == _selectedSeatId);
    _selectedSeatId = null;
    notifyListeners();
    try {
      await _db.collection('passengers').add({
        'tripID': _tripId,
        'name': passengerName,
        'department': _department,
        'seatLabel': seat.label,
      });
      return null;
    } catch (e) {
      debugPrint('ManifestService.confirmSelection failed: $e');
      return 'Could not save to the manifest ($e). Please try again.';
    }
  }

  /// Renames the passenger already boarded in [seatId]. Returns null on
  /// success, or a user-facing reason the save failed.
  Future<String?> renameSeat(String seatId, String newName) async {
    final seat = _seats.firstWhere((s) => s.id == seatId);
    if (seat.docId == null) return 'This seat has no passenger to change.';
    try {
      await _db.collection('passengers').doc(seat.docId).update({'name': newName});
      return null;
    } catch (e) {
      debugPrint('ManifestService.renameSeat failed: $e');
      return 'Could not update the manifest ($e). Please try again.';
    }
  }

  /// Removes the passenger boarded in [seatId], freeing the seat back to
  /// available. Returns null on success, or a user-facing reason it failed.
  ///
  /// This soft-deletes (marks `removed: true`) instead of calling
  /// `.delete()`. A hard delete either needs delete permission the
  /// passenger role may not have under the shared Firestore rules, or —
  /// even when it succeeds — leaves the record's absence indistinguishable
  /// from "never seated", which the legacy/seatless-record fallback above
  /// would then reassign into the very seat that was just freed, making
  /// the passenger appear to come back.
  Future<String?> clearSeat(String seatId) async {
    final seat = _seats.firstWhere((s) => s.id == seatId);
    if (seat.docId == null) return 'This seat has no passenger to remove.';
    try {
      await _db.collection('passengers').doc(seat.docId).update({'removed': true});
      return null;
    } catch (e) {
      debugPrint('ManifestService.clearSeat failed: $e');
      return 'Could not update the manifest ($e). Please try again.';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
