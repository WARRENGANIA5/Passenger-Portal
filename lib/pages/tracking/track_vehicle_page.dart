import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/vehicle.dart';
import '../../services/location_service.dart';
import '../../services/vehicle_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_pill.dart';

class TrackVehiclePage extends StatefulWidget {
  const TrackVehiclePage({super.key});

  @override
  State<TrackVehiclePage> createState() => _TrackVehiclePageState();
}

class _TrackVehiclePageState extends State<TrackVehiclePage> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _locationService.addListener(_onLocationChanged);
    _locationService.start();
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _locationService.removeListener(_onLocationChanged);
    _locationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehicleService = context.watch<VehicleService>();
    final vehicle = vehicleService.vehicle;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    if (_mapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.move(vehicle.position, _mapController.camera.zoom);
      });
    }

    final map = _VehicleMap(
      vehicle: vehicle,
      route: vehicleService.routePreview,
      myLocation: _locationService.position,
      mapController: _mapController,
      onMapReady: () => setState(() => _mapReady = true),
    );

    final infoPanel = _VehicleInfoPanel(vehicle: vehicle, locationService: _locationService);

    return Scaffold(
      body: isWide
          ? Row(
              children: [
                Expanded(flex: 7, child: map),
                Container(width: 1, color: AppColors.border),
                SizedBox(width: 360, child: SingleChildScrollView(child: infoPanel)),
              ],
            )
          : Column(
              children: [
                SizedBox(height: 320, child: map),
                Expanded(child: SingleChildScrollView(child: infoPanel)),
              ],
            ),
    );
  }
}

class _VehicleMap extends StatelessWidget {
  const _VehicleMap({
    required this.vehicle,
    required this.route,
    required this.myLocation,
    required this.mapController,
    required this.onMapReady,
  });

  final Vehicle vehicle;
  final List<LatLng> route;
  final LatLng? myLocation;
  final MapController mapController;
  final VoidCallback onMapReady;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: vehicle.position,
        initialZoom: 14,
        onMapReady: onMapReady,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'ph.edu.gsu.passenger_portal',
        ),
        PolylineLayer(
          polylines: [
            Polyline(points: route, color: AppColors.primary, strokeWidth: 4),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: route.last,
              width: 34,
              height: 34,
              alignment: Alignment.topCenter,
              child: const Icon(Icons.location_on, color: AppColors.danger, size: 34),
            ),
            if (myLocation != null)
              Marker(
                point: myLocation!,
                width: 22,
                height: 22,
                child: const _MyLocationDot(),
              ),
            Marker(
              point: vehicle.position,
              width: 40,
              height: 40,
              child: const _VehicleMarker(),
            ),
          ],
        ),
        const RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }
}

class _VehicleMarker extends StatelessWidget {
  const _VehicleMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: const Icon(Icons.directions_bus_filled_rounded, color: Colors.white, size: 20),
    );
  }
}

class _MyLocationDot extends StatelessWidget {
  const _MyLocationDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4)],
      ),
      padding: const EdgeInsets.all(3),
      child: const DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF4285F4)),
      ),
    );
  }
}

class _MyLocationStatusRow extends StatelessWidget {
  const _MyLocationStatusRow({required this.locationService});
  final LocationService locationService;

  @override
  Widget build(BuildContext context) {
    late final String text;
    late final Color color;
    switch (locationService.status) {
      case LocationStatus.idle:
      case LocationStatus.requesting:
        text = 'Getting your location…';
        color = AppColors.textMuted;
        break;
      case LocationStatus.granted:
        text = 'Your location is live on the map';
        color = AppColors.success;
        break;
      case LocationStatus.denied:
        text = locationService.error ?? 'Location permission denied.';
        color = AppColors.danger;
        break;
      case LocationStatus.unavailable:
        text = locationService.error ?? 'Live location unavailable.';
        color = AppColors.textMuted;
        break;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.my_location, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color))),
      ],
    );
  }
}

class _VehicleInfoPanel extends StatelessWidget {
  const _VehicleInfoPanel({required this.vehicle, required this.locationService});
  final Vehicle vehicle;
  final LocationService locationService;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Track Vehicle', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              StatusPill.vehicle(vehicle.status),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Live location updates automatically.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 10),
          _MyLocationStatusRow(locationService: locationService),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.heroGradient),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Estimated Arrival', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('${vehicle.etaMinutes} min', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Speed', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('${vehicle.speedKph.round()} km/h', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Vehicle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 12),
          _detailTile(Icons.directions_car_filled_outlined, 'Model', vehicle.model),
          _detailTile(Icons.confirmation_number_outlined, 'Plate Number', vehicle.plateNumber),
          const SizedBox(height: 16),
          const Text('Driver', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  vehicle.driverName.substring(0, 1),
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vehicle.driverName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    Row(
                      children: [
                        const Icon(Icons.star, color: AppColors.warning, size: 14),
                        const SizedBox(width: 4),
                        Text('${vehicle.driverRating}', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Calling driver (demo only).')),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('Call'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening chat with driver (demo only).')),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Message'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
