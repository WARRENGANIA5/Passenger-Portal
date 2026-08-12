import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/trip_request.dart';
import '../../models/vehicle.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../services/manifest_service.dart';
import '../../services/notification_service.dart';
import '../../services/trip_service.dart';
import '../../services/vehicle_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fade_in_stagger.dart';
import '../../widgets/responsive_page.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_pill.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final tripService = context.watch<TripService>();
    final manifest = context.watch<ManifestService>();
    final notifications = context.watch<NotificationService>();
    final vehicle = context.watch<VehicleService>().vehicle;
    final myLocation = context.watch<LocationService>().position;
    final nextTrip = tripService.nextUpcomingTrip;
    final completedTrips = tripService.trips.where((t) => t.status == TripStatus.completed).length;

    return ResponsivePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // page-header
          Text(
            'Welcome back, ${user?.fullName.split(' ').first ?? 'Passenger'} 👋',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          const Text(
            "Here's what's happening with your trips across GSU's Main, Baterna, and Mosqueda campuses.",
            style: TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          ),
          const SizedBox(height: 24),

          // stat-grid: auto-fit, minmax(190px, 1fr), gap 18
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 18.0;
              const minCardWidth = 190.0;
              final columns = ((constraints.maxWidth + gap) / (minCardWidth + gap)).floor().clamp(1, 4);
              final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
              final cards = <Widget>[
                StatCard(
                  icon: Icons.event_available_outlined,
                  label: 'Next Trip',
                  value: nextTrip == null ? 'None' : DateFormat('MMM d, h:mm a').format(nextTrip.scheduledAt),
                ),
                StatCard(
                  icon: Icons.event_seat_outlined,
                  label: 'Seats Available',
                  value: '${manifest.availableCount}',
                  suffix: 'of ${manifest.totalCount}',
                  accent: StatAccent.secondary,
                ),
                StatCard(
                  icon: Icons.notifications_active_outlined,
                  label: 'Unread Alerts',
                  value: '${notifications.unreadCount}',
                ),
                StatCard(
                  icon: Icons.route_outlined,
                  label: 'Total Trips',
                  value: '${tripService.trips.length}',
                  trendText: '$completedTrips completed',
                  trendPositive: true,
                ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    SizedBox(
                      width: cardWidth,
                      child: FadeInStagger(index: i, child: cards[i]),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // dash-grid: 1fr 1fr, gap 20, collapses under 900px
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 900;
              final tripCard = SectionCard(
                title: 'Next Trip',
                trailing: nextTrip == null ? null : StatusPill.trip(nextTrip.status),
                child: nextTrip == null
                    ? _EmptyNextTrip(onRequest: () => context.go('/trip-request'))
                    : _NextTripDetails(trip: nextTrip),
              );
              // Prefer the driver Admin assigned to *this trip* in Requisition
              // & Approval (`assignedDriverName`) over the vehicle's own
              // general-purpose `driver` field — a vehicle's regular driver
              // and the driver approved for a specific trip aren't always
              // the same person.
              final approvedDriverName = nextTrip?.assignedDriverName ?? '';
              final vehicleCard = SectionCard(
                title: 'Vehicle Status',
                trailing: StatusPill.vehicle(vehicleStatusForTrip(nextTrip?.status)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _InfoRow(icon: Icons.directions_car_outlined, label: 'Vehicle', value: '${vehicle.model} · ${vehicle.plateNumber}'),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.person_outline,
                      label: 'Driver',
                      value: approvedDriverName.isNotEmpty ? approvedDriverName : vehicle.driverName,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.timer_outlined,
                      label: 'ETA',
                      value: vehicle.etaMinutes != null ? '${vehicle.etaMinutes} min · ${vehicle.speedKph?.round() ?? 0} km/h' : 'Calculating…',
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/track-vehicle'),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('View on map'),
                    ),
                  ],
                ),
              );

              if (stacked) {
                return Column(
                  children: [
                    FadeInStagger(index: 4, child: tripCard),
                    const SizedBox(height: 20),
                    FadeInStagger(index: 5, child: vehicleCard),
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: FadeInStagger(index: 4, child: tripCard)),
                    const SizedBox(width: 20),
                    Expanded(flex: 2, child: FadeInStagger(index: 5, child: vehicleCard)),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          FadeInStagger(
            index: 6,
            child: SectionCard(
              title: 'Location Preview',
              trailing: TextButton(onPressed: () => context.go('/track-vehicle'), child: const Text('Open full map')),
              child: _LocationPreviewMap(vehicle: vehicle, myLocation: myLocation),
            ),
          ),
          const SizedBox(height: 20),
          FadeInStagger(
            index: 7,
            child: SectionCard(
              title: 'Quick Actions',
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _QuickAction(icon: Icons.add_road, label: 'Request a Trip', onTap: () => context.go('/trip-request')),
                  _QuickAction(icon: Icons.map, label: 'Track Vehicle', onTap: () => context.go('/track-vehicle')),
                  _QuickAction(icon: Icons.event_seat, label: 'Seat Manifest', onTap: () => context.go('/manifest')),
                  _QuickAction(icon: Icons.notifications, label: 'Notifications', onTap: () => context.go('/notifications')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FadeInStagger(
            index: 8,
            child: SectionCard(
              title: 'Recent Trips',
              trailing: TextButton(onPressed: () => context.go('/trip-request'), child: const Text('New request')),
              child: tripService.trips.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('No trips yet.', style: TextStyle(color: AppColors.textMuted)),
                    )
                  : Column(
                      children: [
                        for (final trip in tripService.trips.take(4)) _ActivityTile(trip: trip),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small, non-interactive map preview (vehicle + the passenger's own live
/// location) — tapping it opens the full, interactive Track Vehicle page.
/// Mirrors the "mini map card on the home screen" pattern from consumer
/// ride apps like Google Maps/Grab.
class _LocationPreviewMap extends StatelessWidget {
  const _LocationPreviewMap({required this.vehicle, required this.myLocation});
  final Vehicle vehicle;
  final LatLng? myLocation;

  @override
  Widget build(BuildContext context) {
    final points = [vehicle.position, ?myLocation];
    final options = points.length > 1
        ? MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(36),
            ),
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          )
        : MapOptions(
            initialCenter: vehicle.position,
            initialZoom: 14,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 200,
        child: Stack(
          children: [
            FlutterMap(
              options: options,
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'ph.edu.gsu.passenger_portal',
                ),
                MarkerLayer(
                  markers: [
                    if (vehicle.hasLocation)
                      Marker(
                        point: vehicle.position,
                        width: 36,
                        height: 36,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.directions_bus_filled_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    if (myLocation != null)
                      Marker(
                        point: myLocation!,
                        width: 20,
                        height: 20,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4)],
                          ),
                          padding: const EdgeInsets.all(3),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF4285F4)),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (!vehicle.hasLocation)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                  child: const Text(
                    'Waiting for vehicle location…',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ),
              ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => context.go('/track-vehicle'),
                  child: myLocation == null
                      ? Align(
                          alignment: Alignment.bottomLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                              child: const Text(
                                'Getting your location…',
                                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 180,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _NextTripDetails extends StatefulWidget {
  const _NextTripDetails({required this.trip});
  final TripRequest trip;

  @override
  State<_NextTripDetails> createState() => _NextTripDetailsState();
}

class _NextTripDetailsState extends State<_NextTripDetails> {
  bool _cancelling = false;

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel this trip request?'),
        content: const Text('This cannot be undone. You\'ll need to submit a new request if you still need a ride.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel trip', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await context.read<TripService>().cancel(widget.trip.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Trip request cancelled.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not cancel — this trip may have already been processed by dispatch.')),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoRow(icon: Icons.location_on_outlined, label: 'Place to be visited', value: trip.dropoff),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _InfoRow(icon: Icons.schedule, label: 'Scheduled', value: DateFormat('MMM d, h:mm a').format(trip.scheduledAt))),
            Expanded(child: _InfoRow(icon: Icons.people_outline, label: 'Passengers', value: '${trip.passengerCount}')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _InfoRow(
                icon: Icons.airport_shuttle_outlined,
                label: 'Vehicle Type',
                value: trip.assignedVehicleType.isEmpty ? 'Pending assignment' : trip.assignedVehicleType,
              ),
            ),
            if (trip.notes.isNotEmpty)
              Expanded(child: _InfoRow(icon: Icons.notes_outlined, label: 'Notes', value: trip.notes)),
          ],
        ),
        // Self-cancel is only allowed by Firestore rules while the request
        // is still Pending (unapproved) — once Admin approves/rejects it,
        // the passenger can no longer revoke it themselves.
        if (trip.status == TripStatus.pending) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _cancelling ? null : _confirmCancel,
              icon: const Icon(Icons.close, size: 18),
              label: Text(_cancelling ? 'Cancelling…' : 'Cancel Trip Request'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyNextTrip extends StatelessWidget {
  const _EmptyNextTrip({required this.onRequest});
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('You have no upcoming trips.', style: TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRequest,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Submit a trip request'),
        ),
      ],
    );
  }
}

/// Activity-list style row: a small status-colored dot bullet, a bold
/// primary line, and a muted meta line — mirrors the shared
/// `.activity-list` pattern used for recent-activity feeds.
class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.trip});
  final TripRequest trip;

  Color get _dotColor {
    switch (trip.status) {
      case TripStatus.pending:
        return AppColors.warning;
      case TripStatus.confirmed:
        return AppColors.info;
      case TripStatus.ongoing:
        return AppColors.accentDark;
      case TripStatus.completed:
        return AppColors.success;
      case TripStatus.cancelled:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: _dotColor, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.dropoff,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.text),
                ),
                Text(
                  DateFormat('MMM d, y · h:mm a').format(trip.scheduledAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill.trip(trip.status),
        ],
      ),
    );
  }
}
