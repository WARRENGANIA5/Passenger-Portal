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

    _watch();
  }

  void _watch() {
    _watchId = web.window.navigator.geolocation.watchPosition(
      ((web.GeolocationPosition pos) {
        _position = LatLng(pos.coords.latitude, pos.coords.longitude);
        _status = LocationStatus.granted;
        _error = null;
        notifyListeners();
      }).toJS,
      ((web.GeolocationPositionError err) {
        switch (err.code) {
          case web.GeolocationPositionError.PERMISSION_DENIED:
            _status = LocationStatus.denied;
            _error = 'Location permission denied. Allow location access in your browser '
                '(click the lock/site-info icon next to the address bar) to see your position.';
            notifyListeners();
            break;
          case web.GeolocationPositionError.POSITION_UNAVAILABLE:
            _status = LocationStatus.unavailable;
            _error = 'Your device could not determine a location. Check that location '
                "services are turned on in your computer's system settings (not just the "
                'browser), then reload this page.';
            notifyListeners();
            break;
          case web.GeolocationPositionError.TIMEOUT:
            // A single slow GPS/Wi-Fi fix isn't a real failure — silently
            // replace the stalled watch instead of leaving the user stuck.
            stop();
            _watch();
            break;
          default:
            _status = LocationStatus.unavailable;
            _error = err.message;
            notifyListeners();
        }
      }).toJS,
      web.PositionOptions(enableHighAccuracy: true, timeout: 10000, maximumAge: 5000),
    );
  }

  /// Re-requests location. `start()` only ever runs once (at app boot), so
  /// without this, a denial is permanent in the UI even after the user
  /// fixes it (re-allows the site in their browser's address-bar site
  /// settings, or turns on their OS-level location toggle) — the status
  /// would otherwise stay stuck on "denied" until a full page reload.
  void retry() {
    stop();
    start();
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
