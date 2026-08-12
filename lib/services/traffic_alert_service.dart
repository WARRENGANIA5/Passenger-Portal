import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/traffic_alert.dart';

/// Read-only mirror of Admin's GIS Monitoring Traffic Alerts (`trafficAlerts`
/// collection) — the passenger has no way to add/edit these, only to be
/// notified when Admin publishes a new one (see NotificationService).
class TrafficAlertService extends ChangeNotifier {
  TrafficAlertService() {
    _sub = FirebaseFirestore.instance.collection('trafficAlerts').snapshots().listen((snap) {
      _alerts = snap.docs.map((d) => TrafficAlert.fromFirestore(d.id, d.data())).toList();
      notifyListeners();
    });
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<TrafficAlert> _alerts = [];
  List<TrafficAlert> get alerts => List.unmodifiable(_alerts);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
