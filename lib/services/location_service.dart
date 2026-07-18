import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/auth_storage.dart';

class LocationService {
  Future<void> updateLocationInBackground() async {
    try {
      final authStorage = AuthStorage();
      final isLoggedIn = await authStorage.isLoggedIn();
      if (!isLoggedIn) {
        debugPrint('[LocationService] User not logged in, skipping background location update');
        return;
      }

      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isServiceEnabled) {
        debugPrint('[LocationService] Location service disabled, skipping background location update');
        return;
      }

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 10),
          ),
        );

        final apiService = ApiService();
        final response = await apiService.post(
          ApiEndpoints.updateLocation,
          body: {
            'latitude': position.latitude,
            'longitude': position.longitude,
          },
          requiresAuth: true,
        );

        if (response.statusCode == 200) {
          debugPrint('[LocationService] Background location updated successfully: (${position.latitude}, ${position.longitude})');
        } else {
          debugPrint('[LocationService] Background location update API failed: ${response.statusCode} - ${response.body}');
        }
      } else {
        debugPrint('[LocationService] Location permission not granted ($permission), skipping background location update');
      }
    } catch (e) {
      debugPrint('[LocationService] Error updating location in background: $e');
    }
  }
  Future<bool> handlePermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Service is not enabled, return false so the BLoC can handle it
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  Future<bool> openSettings() async {
    return await Geolocator.openAppSettings();
  }

  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  Future<Position?> getCurrentLocation() async {
    try {
      final hasPermission = await handlePermission();
      if (!hasPermission) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }

  double calculateDistance(double startLat, double startLng, double endLat, double endLng) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng) / 1000; // to KM
  }
}

