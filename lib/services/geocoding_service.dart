import 'dart:js_interop';

import 'package:latlong2/latlong.dart';

@JS('gsuReverseGeocode')
external JSPromise<JSString?> _reverseGeocode(double lat, double lng);

/// Resolves GPS coordinates to a real street address via the Google Maps
/// Geocoder (see the `gsuReverseGeocode` shim in web/index.html), so the
/// Directions card's "From" field reads like an actual place instead of a
/// generic "location is live" status — the same as typing "My Location"
/// into real Google Maps.
class GeocodingService {
  static final Map<String, String> _cache = {};

  static Future<String?> reverseGeocode(LatLng position) async {
    final key = '${position.latitude.toStringAsFixed(5)},${position.longitude.toStringAsFixed(5)}';
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      final address = (await _reverseGeocode(position.latitude, position.longitude).toDart)?.toDart;
      if (address != null) _cache[key] = address;
      return address;
    } catch (_) {
      return null;
    }
  }
}
