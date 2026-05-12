import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/geo_nearby/data/models/geo_peer_model.dart';
import 'package:unity/services/api_service.dart';

abstract class GeoNearbyRemoteDataSource {
  Future<void> updateLocation(double latitude, double longitude);
  Future<void> toggleVisibility(bool isVisible);
  Future<List<GeoPeerModel>> getNearbyPeers(double radiusKm, int limit);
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
        print('Update location API failed: ${response.body}');
      }
    } catch (e) {
      print('Update location error: $e');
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
        print('Toggle visibility API failed: ${response.body}');
      }
    } catch (e) {
      print('Toggle visibility error: $e');
    }
  }

  @override
  Future<List<GeoPeerModel>> getNearbyPeers(double radiusKm, int limit) async {
    try {
      final response = await apiService.get(
        '${ApiEndpoints.nearbyPeers}?radius_km=$radiusKm&limit=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> items = data['data']['items'] ?? [];
        return items.map((json) => GeoPeerModel.fromJson(json)).toList();
      } else {
        print('Fetch peers API failed: ${response.body}');
        return [];
      }
    } catch (e) {
      print('Fetch peers error: $e');
      return [];
    }
  }
}

