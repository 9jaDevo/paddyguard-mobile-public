import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Why the phone's location is not available.
enum LocationProblem { serviceOff, denied, deniedForever, failed }

/// Result of asking for the phone's location: either a point or a problem.
class LocationResult {
  final LatLng? point;

  /// Accuracy radius in metres, when known.
  final double? accuracy;
  final LocationProblem? problem;

  const LocationResult.found(LatLng this.point, this.accuracy) : problem = null;
  const LocationResult.failed(LocationProblem this.problem)
      : point = null,
        accuracy = null;

  bool get ok => point != null;
}

/// Finds where the farmer is, so the Help tab can show the nearest centre.
///
/// Works offline: GPS needs no internet. Asks for permission only when the
/// Help tab is opened, and never tracks in the background.
class LocationService {
  static const _timeLimit = Duration(seconds: 20);

  /// A last-known fix (instant, may be old) — good enough to sort the list
  /// while a fresh fix is found.
  Future<LatLng?> lastKnown() async {
    try {
      if (!await _hasPermission()) return null;
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Asks for permission if needed, then gets a fresh GPS fix.
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationProblem.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationProblem.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failed(LocationProblem.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _timeLimit,
        ),
      );
      return LocationResult.found(LatLng(p.latitude, p.longitude), p.accuracy);
    } on TimeoutException {
      // No fresh fix in time (indoors, weak GPS): fall back to the last one.
      final last = await lastKnown();
      return last == null
          ? const LocationResult.failed(LocationProblem.failed)
          : LocationResult.found(last, null);
    } catch (_) {
      return const LocationResult.failed(LocationProblem.failed);
    }
  }

  Future<bool> _hasPermission() async {
    final p = await Geolocator.checkPermission();
    return p == LocationPermission.always || p == LocationPermission.whileInUse;
  }

  /// Opens the phone's location switch (for [LocationProblem.serviceOff]).
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  /// Opens this app's settings page (for [LocationProblem.deniedForever]).
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// Straight-line distance in metres.
  static double distance(LatLng a, LatLng b) => Geolocator.distanceBetween(
      a.latitude, a.longitude, b.latitude, b.longitude);
}
