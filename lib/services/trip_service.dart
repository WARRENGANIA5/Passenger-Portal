import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/trip_request.dart';
import 'audit_service.dart';

/// Trip requests submitted by the signed-in passenger, live from the
/// `trips` Firestore collection shared with the GSU.Go Admin dashboard.
class TripService extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _uid;

  List<TripRequest> _trips = [];
  List<TripRequest> get trips => List.unmodifiable(_trips);

  void attachUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _trips = [];
    if (uid == null) {
      notifyListeners();
      return;
    }
    _sub = _db
        .collection('trips')
        .where('requestedByUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      _trips = snap.docs.map((d) => TripRequest.fromFirestore(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    });
  }

  TripRequest? get nextUpcomingTrip {
    final upcoming = _trips.where(
      (t) => t.status == TripStatus.confirmed || t.status == TripStatus.ongoing,
    ).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  /// The trip to seat passengers against: prefers a confirmed/ongoing trip,
  /// but falls back to the most recently submitted pending trip so seat
  /// assignment isn't blocked while a request is still awaiting Admin
  /// approval.
  TripRequest? get tripForBoarding {
    if (nextUpcomingTrip != null) return nextUpcomingTrip;
    final pending = _trips.where((t) => t.status == TripStatus.pending).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return pending.isEmpty ? null : pending.first;
  }

  Future<void> submit({
    required String placeToVisit,
    required String purpose,
    required DateTime scheduledAt,
    required int passengerCount,
    required String department,
    required String requisitionerName,
    required String positionDesignation,
    required String contactNumber,
  }) async {
    final uid = _uid;
    // Surfaced to the caller instead of a silent no-op — the Submit Request
    // page treats a normal return from this call as success (shows the
    // "submitted" banner and clears the form), so returning quietly here
    // would tell the passenger their request went through when nothing was
    // ever written to Firestore.
    if (uid == null) {
      throw Exception('You must be signed in to submit a trip request.');
    }
    final dateStr =
        '${scheduledAt.year.toString().padLeft(4, '0')}-${scheduledAt.month.toString().padLeft(2, '0')}-${scheduledAt.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';
    await _db.collection('trips').add({
      // Passengers no longer pick a pickup point or vehicle class on this
      // form (it now mirrors the Admin's Service Vehicle Request slip) —
      // origin defaults the same way the Admin's own Requisition form does,
      // and vehicle assignment is left to Admin approval.
      'origin': 'Main Campus',
      'destination': placeToVisit,
      'date': dateStr,
      'time': timeStr,
      'passengers': passengerCount,
      'purpose': purpose,
      'department': department,
      'requisitionerName': requisitionerName,
      'positionDesignation': positionDesignation,
      'contactNumber': contactNumber,
      'vehicleID': '',
      'driverID': '',
      'status': 'Pending',
      'requestedByUid': uid,
      // Vehicle type isn't picked by the passenger — it's set by Admin on
      // approval (`vehicleType`, alongside `assignedDriverName`/
      // `assignedVehiclePlate`/`assignedVehicleModel`) once a real vehicle
      // is assigned in Requisition & Approval.
      // When this request was actually submitted — distinct from `date`
      // (the trip's *scheduled* date). Sorting/selecting "the most recently
      // submitted trip" (see `tripForBoarding` below) needs this; using
      // `date` for that purpose picks whichever trip is scheduled furthest
      // in the future, not whichever was submitted most recently.
      'submittedAt': DateTime.now().toIso8601String(),
    });
    await logPassengerActivity('Requested a trip to $placeToVisit', requisitionerName);
  }

  /// Throws if the write is rejected — most commonly because Admin already
  /// approved/rejected this trip, which revokes the passenger's self-cancel
  /// permission (see firestore.rules). Callers must surface that failure
  /// instead of assuming the cancel went through.
  Future<void> cancel(String tripId) async {
    await _db.collection('trips').doc(tripId).update({'status': 'Rejected'});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
