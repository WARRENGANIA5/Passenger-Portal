import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Free-text place search via OpenStreetMap's Nominatim API — no key
/// needed, same no-cost approach the Admin dashboard uses
/// (gsu-go/src/services/directionsService.js), so a passenger can type any
/// destination for the Directions tool without requiring Google Places API
/// billing.
class PlaceResult {
  const PlaceResult({required this.label, required this.position});
  final String label;
  final LatLng position;
}

class PlaceSearchService {
  static const _searchUrl = 'https://nominatim.openstreetmap.org/search';

  static Future<List<PlaceResult>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return [];

    final uri = Uri.parse(_searchUrl).replace(queryParameters: {
      'format': 'jsonv2',
      'q': trimmed,
      'countrycodes': 'ph',
      'viewbox': '122.0,11.2,123.2,10.2',
      'limit': '6',
    });
    final res = await http.get(uri, headers: {'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw Exception('Unable to search for that place right now.');
    }
    final data = jsonDecode(res.body) as List<dynamic>;
    return data.map((r) {
      final map = r as Map<String, dynamic>;
      return PlaceResult(
        label: map['display_name'] as String,
        position: LatLng(
          double.parse(map['lat'] as String),
          double.parse(map['lon'] as String),
        ),
      );
    }).toList();
  }
}
