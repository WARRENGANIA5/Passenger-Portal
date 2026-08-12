import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../models/notification_item.dart';
import '../models/traffic_alert.dart';
import '../models/trip_request.dart';

/// Derives real notifications from trip status changes and vehicle ETA —
/// there's no push/server-side notification pipeline, so this watches
/// TripService/VehicleService (see main.dart's ProxyProvider2 wiring) and
/// synthesizes an item for each transition it observes locally.
class NotificationService extends ChangeNotifier {
  static const _uuid = Uuid();
  static const _etaNotifyThresholdMinutes = 15;

  final List<NotificationItem> _items = [];
  final Map<String, TripStatus> _knownTripStatus = {};
  bool _tripsPrimed = false;

  String? _etaTrackedVehicleTag;
  bool _etaNotified = false;

  String? _chatTripId;
  final Set<String> _knownMessageIds = {};
  bool _chatPrimed = false;

  final Set<String> _knownAlertIds = {};
  bool _alertsPrimed = false;

  List<NotificationItem> get items =>
      List.unmodifiable(_items..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  int get unreadCount => _items.where((n) => !n.read).length;

  void markAsRead(String id) {
    final index = _items.indexWhere((n) => n.id == id);
    if (index == -1 || _items[index].read) return;
    _items[index] = _items[index].copyWith(read: true);
    notifyListeners();
  }

  void markAllAsRead() {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(read: true);
    }
    notifyListeners();
  }

  void add(NotificationItem item) {
    _items.add(item);
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    _items.clear();
    notifyListeners();
  }

  /// Diffs incoming trips against previously seen statuses and emits a
  /// notification for each real transition. Skipped on the very first sync
  /// (right after login) so the passenger isn't dumped a notification for
  /// every trip that was already in its current state before they opened
  /// the app.
  void syncTrips(List<TripRequest> trips, {required bool enabled}) {
    if (!_tripsPrimed) {
      for (final t in trips) {
        _knownTripStatus[t.id] = t.status;
      }
      _tripsPrimed = true;
      return;
    }

    for (final t in trips) {
      final previous = _knownTripStatus[t.id];
      _knownTripStatus[t.id] = t.status;
      if (previous == null || previous == t.status) continue;

      final when = DateFormat('MMM d, h:mm a').format(t.scheduledAt);
      String? title;
      String? message;
      switch (t.status) {
        case TripStatus.confirmed:
          title = 'Trip request confirmed';
          message = 'Your trip to ${t.dropoff} has been confirmed for $when.';
          break;
        case TripStatus.ongoing:
          title = 'Your trip has started';
          message = 'Your ride to ${t.dropoff} is now ongoing.';
          break;
        case TripStatus.completed:
          title = 'Trip completed';
          message = 'Your trip to ${t.dropoff} has been marked completed.';
          break;
        case TripStatus.cancelled:
          title = 'Trip cancelled';
          message = 'Your trip to ${t.dropoff} was cancelled.';
          break;
        case TripStatus.pending:
          break;
      }
      if (title == null || message == null) continue;
      if (!enabled) continue;
      add(NotificationItem(
        id: _uuid.v4(),
        title: title,
        message: message,
        type: NotificationType.trip,
        createdAt: DateTime.now(),
      ));
    }

    // Drop tracking for trips that no longer exist, so a long session
    // doesn't accumulate unbounded state for deleted trips.
    _knownTripStatus.removeWhere((id, _) => trips.every((t) => t.id != id));
  }

  /// Fires once when the assigned vehicle's ETA first drops to
  /// [_etaNotifyThresholdMinutes] or under for the current trip, resetting
  /// whenever the tracked vehicle changes (or is cleared) so the next ride
  /// can notify again.
  void syncVehicleEta({
    required String? vehicleTag,
    required String plateNumber,
    required int? etaMinutes,
    required bool enabled,
  }) {
    if (vehicleTag != _etaTrackedVehicleTag) {
      _etaTrackedVehicleTag = vehicleTag;
      _etaNotified = false;
    }
    if (vehicleTag == null || etaMinutes == null) return;

    if (etaMinutes <= _etaNotifyThresholdMinutes) {
      if (_etaNotified) return;
      _etaNotified = true;
      if (!enabled) return;
      add(NotificationItem(
        id: _uuid.v4(),
        title: 'Vehicle is $etaMinutes minutes away',
        message: 'Your ride ${plateNumber.isNotEmpty ? plateNumber : 'vehicle'} is en route to your pickup point.',
        type: NotificationType.vehicle,
        createdAt: DateTime.now(),
      ));
    } else {
      _etaNotified = false;
    }
  }

  /// Fires once for each new message from the driver on the passenger's
  /// current chat thread (skips the passenger's own messages). Re-primes
  /// whenever the thread's trip changes so switching trips doesn't dump a
  /// notification for that trip's entire message history, and skipped on
  /// the very first sync of a thread for the same reason `syncTrips` skips
  /// its first sync.
  void syncChatMessages(String? tripId, List<ChatMessage> messages, String? myUid) {
    if (tripId != _chatTripId) {
      _chatTripId = tripId;
      _knownMessageIds.clear();
      _chatPrimed = false;
    }
    if (!_chatPrimed) {
      _knownMessageIds.addAll(messages.map((m) => m.id));
      _chatPrimed = true;
      return;
    }

    for (final m in messages) {
      if (_knownMessageIds.contains(m.id)) continue;
      _knownMessageIds.add(m.id);
      if (m.senderUid == myUid) continue;
      add(NotificationItem(
        id: _uuid.v4(),
        title: 'New message',
        message: m.text,
        type: NotificationType.message,
        createdAt: m.sentAt,
      ));
    }
  }

  /// Fires once for each new alert Admin publishes on GIS Monitoring's
  /// Traffic Alerts. Skipped on the very first sync so logging in doesn't
  /// dump a notification for every alert already active.
  void syncTrafficAlerts(List<TrafficAlert> alerts) {
    if (!_alertsPrimed) {
      _knownAlertIds.addAll(alerts.map((a) => a.id));
      _alertsPrimed = true;
      return;
    }

    for (final a in alerts) {
      if (_knownAlertIds.contains(a.id)) continue;
      _knownAlertIds.add(a.id);
      add(NotificationItem(
        id: _uuid.v4(),
        title: 'Traffic alert: ${a.road}',
        message: a.note.isNotEmpty ? a.note : '${a.level} traffic reported.',
        type: NotificationType.traffic,
        createdAt: DateTime.now(),
      ));
    }

    // Drop tracking for alerts Admin has since removed, so a long session
    // doesn't accumulate unbounded state.
    _knownAlertIds.removeWhere((id) => alerts.every((a) => a.id != id));
  }
}
