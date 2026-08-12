import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Road-based directions via the public OSRM routing API (no key
/// required) — same endpoint the Admin dashboard uses
/// (gsu-go/src/services/directionsService.js), so all three apps produce
/// the same route/ETA for the same origin/destination.
class RouteResult {
  const RouteResult({required this.route, required this.distanceKm, required this.durationMin});

  final List<LatLng> route;
  final double distanceKm;
  final double durationMin;
}

class RoutingService {
  static const _osrmRouteUrl = 'https://router.project-osrm.org/route/v1/driving';

  static Future<RouteResult> getDirections(LatLng origin, LatLng destination) async {
    final url = Uri.parse(
      '$_osrmRouteUrl/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}'
      '?overview=full&geometries=geojson',
    );
    final res = await http.get(url);
    if (res.statusCode != 200) {
      throw Exception('Unable to fetch directions right now.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final routes = data['routes'] as List<dynamic>?;
    if (routes == null || routes.isEmpty) {
      throw Exception('No route found between those points.');
    }
    final route = routes.first as Map<String, dynamic>;
    final coordinates = (route['geometry']['coordinates'] as List<dynamic>)
        .map((c) => LatLng(
              ((c as List<dynamic>)[1] as num).toDouble(),
              (c[0] as num).toDouble(),
            ))
        .toList();
    return RouteResult(
      route: coordinates,
      distanceKm: (route['distance'] as num) / 1000,
      durationMin: (route['duration'] as num) / 60,
    );
  }
}
