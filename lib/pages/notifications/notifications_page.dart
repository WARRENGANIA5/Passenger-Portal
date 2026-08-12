import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/notification_item.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<NotificationService>();
    final items = service.items;

    return ResponsivePage(
      maxWidth: 820,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Notifications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ),
              if (service.unreadCount > 0)
                TextButton.icon(
                  onPressed: service.markAllAsRead,
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text('Mark all as read'),
                ),
              if (items.isNotEmpty)
                TextButton.icon(
                  onPressed: service.clearAll,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: const Text('Clear all'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            service.unreadCount == 0 ? "You're all caught up." : '${service.unreadCount} unread notification(s)',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 20),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: items.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text('No notifications yet.', style: TextStyle(color: AppColors.textMuted))),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        _NotificationTile(
                          item: items[i],
                          onTap: () => service.markAsRead(items[i].id),
                          onDelete: () => service.remove(items[i].id),
                        ),
                        if (i != items.length - 1) const Divider(height: 1),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap, required this.onDelete});
  final NotificationItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  IconData get _icon {
    switch (item.type) {
      case NotificationType.trip:
        return Icons.route_outlined;
      case NotificationType.vehicle:
        return Icons.directions_car_outlined;
      case NotificationType.message:
        return Icons.chat_bubble_outline;
      case NotificationType.traffic:
        return Icons.warning_amber_outlined;
      case NotificationType.system:
        return Icons.info_outline;
      case NotificationType.promo:
        return Icons.local_offer_outlined;
    }
  }

  Color get _color {
    switch (item.type) {
      case NotificationType.trip:
        return AppColors.info;
      case NotificationType.vehicle:
        return AppColors.accent;
      case NotificationType.message:
        return AppColors.primary;
      case NotificationType.traffic:
        return AppColors.warning;
      case NotificationType.system:
        return AppColors.textMuted;
      case NotificationType.promo:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: item.read ? Colors.transparent : AppColors.primary.withValues(alpha: 0.03),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: _color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(_icon, color: _color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      ),
                      Text(
                        DateFormat('MMM d, h:mm a').format(item.createdAt),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.message, style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4)),
                ],
              ),
            ),
            if (!item.read) ...[
              const SizedBox(width: 10),
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
            ],
            const SizedBox(width: 4),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.close, size: 18),
              color: AppColors.textMuted,
              tooltip: 'Delete notification',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
