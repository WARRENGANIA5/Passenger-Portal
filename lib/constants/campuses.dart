import 'package:latlong2/latlong.dart';

/// The three Guimaras State University campuses served by this fleet.
const List<String> gsuCampuses = [
  'GSU Main Campus',
  'GSU Baterna Campus',
  'GSU Mosqueda Campus',
];

const String otherLocationOption = 'Other (specify below)';

/// Coordinates for the 3 campuses, matching the Admin dashboard's
/// `GUIMARAS_LOCATIONS` (gsu-go/src/services/directionsService.js) so all
/// three apps route to the same points.
const LatLng gsuMainCampusLatLng = LatLng(10.6996, 122.6506);
const LatLng gsuBaternaCampusLatLng = LatLng(10.5834, 122.6708);
const LatLng gsuMosquedaCampusLatLng = LatLng(10.6186, 122.5955);

/// Resolves a free-text pickup/dropoff label to a known campus's
/// coordinates. Trip locations are stored as plain strings (not
/// geocoded), so this matches by keyword rather than exact value —
/// Admin-created trips in particular can use arbitrary text. Returns
/// `null` when the label doesn't match any known campus (e.g. "Other"
/// locations), so callers can show "route unavailable" instead of
/// guessing.
LatLng? resolveCampusLatLng(String? label) {
  if (label == null || label.isEmpty) return null;
  final lower = label.toLowerCase();
  if (lower.contains('baterna')) return gsuBaternaCampusLatLng;
  if (lower.contains('mosqueda')) return gsuMosquedaCampusLatLng;
  if (lower.contains('main') || lower.contains('salvador')) return gsuMainCampusLatLng;
  return null;
}
