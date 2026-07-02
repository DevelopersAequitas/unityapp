import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/geo_nearby/data/models/geo_peer_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:http/http.dart' as http;

abstract class GeoNearbyRemoteDataSource {
  Future<void> updateLocation(double latitude, double longitude);
  Future<void> toggleVisibility(bool isVisible);
  Future<List<GeoPeerModel>> getNearbyPeers(double? radiusKm, int limit);
  Future<List<LatLng>> getDirections(LatLng origin, LatLng destination);
}

class GeoNearbyRemoteDataSourceImpl implements GeoNearbyRemoteDataSource {
  final ApiService apiService;

  GeoNearbyRemoteDataSourceImpl(this.apiService);

  @override
  Future<void> updateLocation(double latitude, double longitude) async {
    try {
      final response = await apiService.post(
        ApiEndpoints.updateLocation,
        body: {
          'latitude': latitude,
          'longitude': longitude,
        },
        requiresAuth: true,
      );
      if (response.statusCode != 200) {
        debugPrint('Update location API failed: ${response.body}');
      }
    } catch (e) {
      debugPrint('Update location error: $e');
    }
  }

  @override
  Future<void> toggleVisibility(bool isVisible) async {
    try {
      final response = await apiService.patch(
        ApiEndpoints.geoVisibility,
        body: {
          'is_visible': isVisible,
        },
        requiresAuth: true,
      );
      if (response.statusCode != 200) {
        debugPrint('Toggle visibility API failed: ${response.body}');
      }
    } catch (e) {
      debugPrint('Toggle visibility error: $e');
    }
  }

  @override
  Future<List<GeoPeerModel>> getNearbyPeers(double? radiusKm, int limit) async {
    try {
      final queryParams = <String, String>{
        'limit': '$limit',
      };
      if (radiusKm != null) {
        queryParams['radius_km'] = '$radiusKm';
      }
      final queryString = Uri(queryParameters: queryParams).query;

      final response = await apiService.get(
        '${ApiEndpoints.nearbyPeers}?$queryString',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> items = data['data']['items'] ?? [];
        return items.map((json) => GeoPeerModel.fromJson(json)).toList();
      } else {
        debugPrint('Fetch peers API failed: ${response.body}');
        return [];
      }
    } catch (e) {
      debugPrint('Fetch peers error: $e');
      return [];
    }
  }

  @override
  Future<List<LatLng>> getDirections(LatLng origin, LatLng destination) async {
    try {
      final url = 'https://maps.googleapis.com/maps/api/directions/json?'
          'origin=${origin.latitude},${origin.longitude}'
          '&destination=${destination.latitude},${destination.longitude}'
          '&mode=driving'
          '&key=${ApiEndpoints.googleMapsApiKey}';

      final response = await http.get(Uri.parse(url));
      debugPrint('Directions API Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Directions API Body Status: ${data['status']}');
        if (data['status'] == 'OK') {
          final polyline = data['routes'][0]['overview_polyline']['points'];
          final points = _decodePolyline(polyline);
          debugPrint('Successfully decoded ${points.length} road points');
          return points;
        } else {
          debugPrint('Directions API Error: ${data['status']}');
          if (data['error_message'] != null) {
            debugPrint('Error Message: ${data['error_message']}');
          }
        }
      }
      return [];
    } catch (e) {
      debugPrint('Get directions error: $e');
      return [];
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }
}

