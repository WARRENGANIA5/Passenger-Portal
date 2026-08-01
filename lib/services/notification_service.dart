import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/notification_item.dart';

class NotificationService extends ChangeNotifier {
  NotificationService() {
    final now = DateTime.now();
    _items.addAll([
      NotificationItem(
        id: _uuid.v4(),
        title: 'Vehicle is 12 minutes away',
        message: 'Your ride GSU 204 (Toyota Hiace) is en route to your pickup point.',
        type: NotificationType.vehicle,
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      NotificationItem(
        id: _uuid.v4(),
        title: 'Trip request confirmed',
        message: 'Your trip to GSU Baterna Campus has been confirmed for today, 3:00 PM.',
        type: NotificationType.trip,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationItem(
        id: _uuid.v4(),
        title: 'Seat assignment updated',
        message: 'You have been assigned seat 2B for your upcoming trip.',
        type: NotificationType.trip,
        createdAt: now.subtract(const Duration(hours: 5)),
        read: true,
      ),
      NotificationItem(
        id: _uuid.v4(),
        title: 'Scheduled maintenance',
        message: 'The portal will undergo brief maintenance tonight from 11 PM to 12 AM.',
        type: NotificationType.system,
        createdAt: now.subtract(const Duration(days: 1)),
        read: true,
      ),
      NotificationItem(
        id: _uuid.v4(),
        title: 'Refer a friend, get a free ride',
        message: 'Invite a colleague to the passenger portal and you both earn a free trip credit.',
        type: NotificationType.promo,
        createdAt: now.subtract(const Duration(days: 2)),
        read: true,
      ),
    ]);
  }

  static const _uuid = Uuid();
  final List<NotificationItem> _items = [];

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
}
