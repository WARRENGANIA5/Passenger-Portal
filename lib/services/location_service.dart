import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:web/web.dart' as web;

enum LocationStatus { idle, requesting, granted, denied, unavailable }

/// Wraps the browser's Geolocation API so the Track Vehicle map can show the
/// passenger's own live position — a "blue dot" alongside the vehicle marker,
/// the same way consumer map apps light up your location as soon as it's
/// granted. Web-only: there is no native location backend in this build.
class LocationService extends ChangeNotifier {
  LatLng? _position;
  LocationStatus _status = LocationStatus.idle;
  String? _error;
  int? _watchId;

  LatLng? get position => _position;
  LocationStatus get status => _status;
  String? get error => _error;

  void start() {
    if (!kIsWeb) {
      _status = LocationStatus.unavailable;
      _error = 'Live location is only available in the web app.';
      notifyListeners();
      return;
    }

    _status = LocationStatus.requesting;
    notifyListeners();

    _watchId = web.window.navigator.geolocation.watchPosition(
      ((web.GeolocationPosition pos) {
        _position = LatLng(pos.coords.latitude, pos.coords.longitude);
        _status = LocationStatus.granted;
        _error = null;
        notifyListeners();
      }).toJS,
      ((web.GeolocationPositionError err) {
        _status = LocationStatus.denied;
        _error = err.code == web.GeolocationPositionError.PERMISSION_DENIED
            ? 'Location permission denied. Allow location access in your browser to see your position.'
            : err.message;
        notifyListeners();
      }).toJS,
      web.PositionOptions(enableHighAccuracy: true, timeout: 10000, maximumAge: 5000),
    );
  }

  void stop() {
    if (kIsWeb && _watchId != null) {
      web.window.navigator.geolocation.clearWatch(_watchId!);
      _watchId = null;
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
