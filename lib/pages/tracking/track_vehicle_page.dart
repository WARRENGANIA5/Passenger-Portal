import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../models/trip_request.dart';
import '../../models/vehicle.dart';
import '../../services/geocoding_service.dart';
import '../../services/location_service.dart';
import '../../services/place_search_service.dart';
import '../../services/routing_service.dart';
import '../../services/trip_service.dart';
import '../../services/vehicle_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/marker_icons.dart';
import '../../widgets/place_search_field.dart';
import '../../widgets/status_pill.dart';

LatLng _toGoogleLatLng(ll.LatLng point) => LatLng(point.latitude, point.longitude);

// Guimaras-area center used to keep the actual Google Map visible and
// interactive even before a vehicle has reported a real GPS fix — showing a
// "no location yet" placeholder *instead of* the map (as an earlier version
// of this page did) made the map itself look like it had disappeared.
const LatLng _defaultMapCenter = LatLng(10.6423, 122.5760);

class TrackVehiclePage extends StatefulWidget {
  const TrackVehiclePage({super.key});

  @override
  State<TrackVehiclePage> createState() => _TrackVehiclePageState();
}

class _TrackVehiclePageState extends State<TrackVehiclePage> {
  final Completer<GoogleMapController> _controller = Completer();
  ll.LatLng? _lastCentered;
  // Local-only: hides the map on this passenger's own screen. Doesn't touch
  // the vehicle's actual tracked location in Firestore — that's Admin's
  // "Clear Location" action in Fleet Management, a separate, permissioned
  // operation.
  bool _locationHidden = false;

  // "Directions" tool state — mirrors the Admin dashboard's GIS Monitoring
  // Directions panel (gsu-go/src/pages/Map/GISMonitoring.jsx): "Your
  // location" as the fixed starting point, a destination chosen by search
  // or map tap, and the resulting road route/ETA. This is independent of
  // the vehicle-tracking route above it. No destination is picked by
  // default — the map shouldn't imply a specific place until the user
  // actually chooses one.
  ll.LatLng? _directionsDestination;
  String? _directionsDestinationLabel;
  List<ll.LatLng>? _directionsRoute;
  double? _directionsDistanceKm;
  double? _directionsDurationMin;
  bool _directionsLoading = false;
  String? _directionsError;

  // The vehicle marker's icon — a colored dot with a white border, matching
  // Admin's GIS Monitoring vehicle style instead of Google's default pin
  // shape. Built once (drawing to a canvas is async) and cached, since it
  // never changes.
  BitmapDescriptor? _vehicleIcon;

  // "Your location" marker icon — a round blue dot (Google's own
  // "#4285F4"), matching Admin's GIS Monitoring myLocationIcon
  // (gsu-go/src/components/Map/FleetMap.jsx) instead of Google's default
  // pin shape, so this reads as the same "blue dot" convention as Admin
  // and real Google Maps.
  BitmapDescriptor? _myLocationIcon;

  // "A"/"B" pin icons for a route's pickup/destination — matching Admin's
  // GIS Monitoring pinIcon (gsu-go/src/components/Map/FleetMap.jsx) instead
  // of Google's default pin shapes.
  BitmapDescriptor? _pickupPinIcon;
  BitmapDescriptor? _destinationPinIcon;

  // "From" address for the Directions card — the passenger's GPS position
  // reverse-geocoded to a real street address, refreshed only when they've
  // moved far enough to matter (see _maybeResolveFromAddress).
  String? _fromAddress;
  ll.LatLng? _fromAddressResolvedFor;
  bool _fromAddressLoading = false;
  static const _distance = ll.Distance();

  @override
  void initState() {
    super.initState();
    createDotMarkerIcon(const Color(0xFF2E9E5B)).then((icon) {
      if (mounted) setState(() => _vehicleIcon = icon);
    });
    createDotMarkerIcon(const Color(0xFF4285F4)).then((icon) {
      if (mounted) setState(() => _myLocationIcon = icon);
    });
    createPinMarkerIcon(AppColors.primary, 'A').then((icon) {
      if (mounted) setState(() => _pickupPinIcon = icon);
    });
    createPinMarkerIcon(AppColors.danger, 'B').then((icon) {
      if (mounted) setState(() => _destinationPinIcon = icon);
    });
  }

  Future<void> _maybeResolveFromAddress(ll.LatLng? position) async {
    if (position == null || _fromAddressLoading) return;
    final resolvedFor = _fromAddressResolvedFor;
    if (resolvedFor != null && _distance.as(ll.LengthUnit.Meter, resolvedFor, position) < 40) {
      return;
    }
    _fromAddressLoading = true;
    final address = await GeocodingService.reverseGeocode(position);
    _fromAddressLoading = false;
    if (!mounted) return;
    setState(() {
      _fromAddressResolvedFor = position;
      if (address != null) _fromAddress = address;
    });
  }

  Future<void> _recenter(ll.LatLng position) async {
    if (_lastCentered == position) return;
    _lastCentered = position;
    // If the user navigates away before the map ever finishes creating
    // (e.g. the Google Maps JS SDK is slow/stuck on a bad API key), this
    // completer only resolves after the page — and its GoogleMap platform
    // view — has already been torn down.
    final controller = await _controller.future;
    if (!mounted) return;
    await controller.animateCamera(CameraUpdate.newLatLng(_toGoogleLatLng(position)));
  }

  void _pickDirectionsDestination(ll.LatLng position, String label) {
    setState(() {
      _directionsDestination = position;
      _directionsDestinationLabel = label;
      _directionsRoute = null;
      _directionsDistanceKm = null;
      _directionsDurationMin = null;
      _directionsError = null;
    });
  }

  void _handleMapTap(LatLng position) {
    _pickDirectionsDestination(ll.LatLng(position.latitude, position.longitude), 'Chosen location');
  }

  Future<void> _getDirections(ll.LatLng? myPosition) async {
    final destination = _directionsDestination;
    if (myPosition == null) {
      setState(() => _directionsError = 'Your location is not available yet.');
      return;
    }
    if (destination == null) {
      setState(() => _directionsError = 'Choose a destination first.');
      return;
    }
    setState(() {
      _directionsLoading = true;
      _directionsError = null;
    });
    try {
      final result = await RoutingService.getDirections(myPosition, destination);
      if (!mounted) return;
      setState(() {
        _directionsRoute = result.route;
        _directionsDistanceKm = result.distanceKm;
        _directionsDurationMin = result.durationMin;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _directionsError = 'Unable to get directions right now.');
    } finally {
      if (mounted) setState(() => _directionsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleService = context.watch<VehicleService>();
    final locationService = context.watch<LocationService>();
    final tripStatus = context.watch<TripService>().nextUpcomingTrip?.status;
    final vehicle = vehicleService.vehicle;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    if (vehicle.hasLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recenter(vehicle.position));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeResolveFromAddress(locationService.position);
    });

    final map = _locationHidden
        ? _HiddenLocation(onShow: () => setState(() => _locationHidden = false))
        : Stack(
            children: [
              _VehicleMap(
                vehicle: vehicle,
                vehicleIcon: _vehicleIcon,
                myLocationIcon: _myLocationIcon,
                pickupPinIcon: _pickupPinIcon,
                destinationPinIcon: _destinationPinIcon,
                route: vehicleService.routePreview,
                myLocationEnabled: locationService.status == LocationStatus.granted,
                myLocation: locationService.position,
                directionsDestination: _directionsDestination,
                directionsDestinationLabel: _directionsDestinationLabel,
                directionsRoute: _directionsRoute,
                onMapCreated: (controller) {
                  if (!_controller.isCompleted) _controller.complete(controller);
                },
                onMapTap: _handleMapTap,
              ),
              Positioned(
                top: 10,
                right: 10,
                child: _DismissButton(onTap: () => setState(() => _locationHidden = true)),
              ),
            ],
          );

    final infoPanel = _VehicleInfoPanel(
      vehicle: vehicle,
      locationService: locationService,
      tripStatus: tripStatus,
      destinationLabel: _directionsDestinationLabel,
      fromAddress: _fromAddress,
      onPickSearchResult: (result) => _pickDirectionsDestination(result.position, result.label),
      onGetDirections: () => _getDirections(locationService.position),
      directionsLoading: _directionsLoading,
      directionsError: _directionsError,
      directionsDistanceKm: _directionsDistanceKm,
      directionsDurationMin: _directionsDurationMin,
    );

    return Scaffold(
      body: isWide
          ? Row(
              children: [
                // 2:1 map-to-panel ratio, matching Admin's GIS Monitoring
                // grid (gsu-go/src/assets/css/theme.css .gis-grid: `2fr 1fr`)
                // instead of a fixed sidebar width.
                Expanded(flex: 2, child: map),
                Container(width: 1, color: AppColors.border),
                Expanded(flex: 1, child: SingleChildScrollView(child: infoPanel)),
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

class _DismissButton extends StatelessWidget {
  const _DismissButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(6),
          child: Icon(Icons.close, size: 18, color: AppColors.text),
        ),
      ),
    );
  }
}

class _HiddenLocation extends StatelessWidget {
  const _HiddenLocation({required this.onShow});
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off_outlined, size: 32, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text('Location hidden', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onShow,
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Show map'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleMap extends StatelessWidget {
  const _VehicleMap({
    required this.vehicle,
    required this.vehicleIcon,
    required this.myLocationIcon,
    required this.pickupPinIcon,
    required this.destinationPinIcon,
    required this.route,
    required this.myLocationEnabled,
    required this.myLocation,
    required this.directionsDestination,
    required this.directionsDestinationLabel,
    required this.directionsRoute,
    required this.onMapCreated,
    required this.onMapTap,
  });

  final Vehicle vehicle;
  final BitmapDescriptor? vehicleIcon;
  final BitmapDescriptor? myLocationIcon;
  final BitmapDescriptor? pickupPinIcon;
  final BitmapDescriptor? destinationPinIcon;
  final List<ll.LatLng> route;
  final bool myLocationEnabled;
  final ll.LatLng? myLocation;
  final ll.LatLng? directionsDestination;
  final String? directionsDestinationLabel;
  final List<ll.LatLng>? directionsRoute;
  final void Function(GoogleMapController) onMapCreated;
  final void Function(LatLng) onMapTap;

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>{
      if (vehicle.hasLocation)
        Marker(
          markerId: const MarkerId('vehicle'),
          position: _toGoogleLatLng(vehicle.position),
          // The colored-dot style Admin's GIS Monitoring uses (falls back to
          // Google's default pin for the brief moment before the dot bitmap
          // finishes drawing on first load).
          icon: vehicleIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(title: vehicle.plateNumber, snippet: vehicle.model),
          zIndexInt: 2,
        ),
      // `route` falls back to a single-point list (just the vehicle's own
      // position) when there's no real trip route yet — showing a
      // "Destination" pin in that case just duplicated the vehicle marker
      // at the same spot instead of pointing at an actual destination, so
      // this needs the same `length > 1` guard as the pickup pin below.
      if (route.length > 1)
        Marker(
          markerId: const MarkerId('destination'),
          position: _toGoogleLatLng(route.last),
          icon: destinationPinIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'Destination'),
        ),
      if (route.length > 1)
        Marker(
          markerId: const MarkerId('origin'),
          position: _toGoogleLatLng(route.first),
          icon: pickupPinIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: 'Pickup'),
        ),
      // "Directions" tool markers — a distinct look from the vehicle-trip
      // markers above so both can be on screen at once without being
      // confused for each other. "Your location" uses the round blue-dot
      // style (falls back to Google's default blue pin for the brief
      // moment before the dot bitmap finishes drawing on first load) to
      // match Admin's GIS Monitoring myLocationIcon.
      if (myLocation != null)
        Marker(
          markerId: const MarkerId('my-location'),
          position: _toGoogleLatLng(myLocation!),
          icon: myLocationIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Your location'),
          zIndexInt: 3,
        ),
      if (directionsDestination != null)
        Marker(
          markerId: const MarkerId('directions-destination'),
          position: _toGoogleLatLng(directionsDestination!),
          icon: destinationPinIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(title: directionsDestinationLabel ?? 'Chosen destination'),
        ),
    };

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: vehicle.hasLocation ? _toGoogleLatLng(vehicle.position) : _defaultMapCenter,
            zoom: vehicle.hasLocation ? 14 : 11,
          ),
          onMapCreated: onMapCreated,
          onTap: onMapTap,
          markers: markers,
          polylines: {
            if (route.length > 1)
              Polyline(
                polylineId: const PolylineId('route'),
                points: route.map(_toGoogleLatLng).toList(),
                color: AppColors.primary,
                width: 4,
              ),
            if (directionsRoute != null && directionsRoute!.length > 1)
              Polyline(
                polylineId: const PolylineId('directions-route'),
                points: directionsRoute!.map(_toGoogleLatLng).toList(),
                color: AppColors.info,
                width: 4,
                patterns: [PatternItem.dash(20), PatternItem.gap(10)],
              ),
          },
          myLocationEnabled: myLocationEnabled,
          myLocationButtonEnabled: myLocationEnabled,
          zoomControlsEnabled: true,
          mapToolbarEnabled: false,
        ),
        if (!vehicle.hasLocation)
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_off_outlined, size: 16, color: AppColors.textMuted),
                  SizedBox(width: 8),
                  Text('Waiting for the vehicle\'s live location…', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
      ],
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
    final retryable = locationService.status == LocationStatus.denied || locationService.status == LocationStatus.unavailable;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.my_location, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color))),
        if (retryable)
          InkWell(
            onTap: locationService.retry,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ),
      ],
    );
  }
}

class _VehicleInfoPanel extends StatelessWidget {
  const _VehicleInfoPanel({
    required this.vehicle,
    required this.locationService,
    required this.tripStatus,
    required this.destinationLabel,
    required this.fromAddress,
    required this.onPickSearchResult,
    required this.onGetDirections,
    required this.directionsLoading,
    required this.directionsError,
    required this.directionsDistanceKm,
    required this.directionsDurationMin,
  });
  final Vehicle vehicle;
  final LocationService locationService;
  final TripStatus? tripStatus;
  final String? destinationLabel;
  final String? fromAddress;
  final void Function(PlaceResult) onPickSearchResult;
  final VoidCallback onGetDirections;
  final bool directionsLoading;
  final String? directionsError;
  final double? directionsDistanceKm;
  final double? directionsDurationMin;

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
              StatusPill.vehicle(vehicleStatusForTrip(tripStatus)),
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
                      Text(
                        vehicle.etaMinutes != null ? '${vehicle.etaMinutes} min' : 'Calculating…',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Speed', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(vehicle.speedKph != null ? '${vehicle.speedKph!.round()} km/h' : '—', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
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
                child: Text(vehicle.driverName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => context.push('/chat'),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Message'),
          ),
          const SizedBox(height: 24),
          _DirectionsCard(
            locationService: locationService,
            destinationLabel: destinationLabel,
            fromAddress: fromAddress,
            onPickSearchResult: onPickSearchResult,
            onGetDirections: onGetDirections,
            loading: directionsLoading,
            error: directionsError,
            distanceKm: directionsDistanceKm,
            durationMin: directionsDurationMin,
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

/// "Get directions from your location" tool — mirrors the Admin dashboard's
/// GIS Monitoring Directions panel: search a place or tap the map, then see
/// the road route/ETA from where you actually are.
class _DirectionsCard extends StatelessWidget {
  const _DirectionsCard({
    required this.locationService,
    required this.destinationLabel,
    required this.fromAddress,
    required this.onPickSearchResult,
    required this.onGetDirections,
    required this.loading,
    required this.error,
    required this.distanceKm,
    required this.durationMin,
  });

  final LocationService locationService;
  final String? destinationLabel;
  final String? fromAddress;
  final void Function(PlaceResult) onPickSearchResult;
  final VoidCallback onGetDirections;
  final bool loading;
  final String? error;
  final double? distanceKm;
  final double? durationMin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.directions_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Directions', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          const Text('From', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.my_location,
                size: 14,
                color: locationService.position != null ? AppColors.success : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  fromAddress ??
                      (locationService.position != null ? 'Your location is live on the map' : 'Getting your location…'),
                  style: TextStyle(
                    fontSize: 12,
                    color: locationService.position != null ? AppColors.success : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('To', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          PlaceSearchField(onSelected: onPickSearchResult),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.place_outlined, size: 16, color: destinationLabel != null ? AppColors.danger : AppColors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  destinationLabel ?? 'No destination chosen yet',
                  style: TextStyle(fontSize: 12.5, color: destinationLabel != null ? AppColors.text : AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Or tap anywhere on the map to drop a pin.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: (loading || locationService.position == null || destinationLabel == null) ? null : onGetDirections,
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(42)),
            child: Text(loading ? 'Getting directions…' : 'Get Directions'),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(10)),
              child: Text(error!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
            ),
          ],
          if (distanceKm != null && durationMin != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DirectionsStat(icon: Icons.straighten, label: 'Distance', value: '${distanceKm!.toStringAsFixed(1)} km'),
                ),
                Expanded(
                  child: _DirectionsStat(icon: Icons.timer_outlined, label: 'ETA', value: '${durationMin!.round()} mins'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DirectionsStat extends StatelessWidget {
  const _DirectionsStat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    );
  }
}
