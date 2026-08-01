import 'package:flutter/material.dart';

import '../models/trip_request.dart';
import '../models/vehicle.dart';
import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});

  factory StatusPill.trip(TripStatus status) {
    switch (status) {
      case TripStatus.pending:
        return StatusPill(label: status.label, color: AppColors.warning);
      case TripStatus.confirmed:
        return StatusPill(label: status.label, color: AppColors.info);
      case TripStatus.ongoing:
        return StatusPill(label: status.label, color: AppColors.accent);
      case TripStatus.completed:
        return StatusPill(label: status.label, color: AppColors.success);
      case TripStatus.cancelled:
        return StatusPill(label: status.label, color: AppColors.danger);
    }
  }

  factory StatusPill.vehicle(VehicleStatus status) {
    switch (status) {
      case VehicleStatus.enRoute:
        return StatusPill(label: status.label, color: AppColors.info);
      case VehicleStatus.arriving:
        return StatusPill(label: status.label, color: AppColors.warning);
      case VehicleStatus.boarding:
        return StatusPill(label: status.label, color: AppColors.accent);
      case VehicleStatus.inTransit:
        return StatusPill(label: status.label, color: AppColors.success);
    }
  }

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
