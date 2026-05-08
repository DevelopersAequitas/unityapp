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
    // API integration commented out for now
    /*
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
        print('Update location API failed');
      }
    } catch (e) {
      print('Update location error: $e');
    }
    */
    print('Mock: Location updated to ($latitude, $longitude)');
  }

  @override
  Future<void> toggleVisibility(bool isVisible) async {
    // API integration commented out for now
    /*
    try {
      final response = await apiService.patch(
        ApiEndpoints.geoVisibility,
        body: {
          'is_visible': isVisible,
        },
        requiresAuth: true,
      );
      if (response.statusCode != 200) {
        print('Toggle visibility API failed');
      }
    } catch (e) {
      print('Toggle visibility error: $e');
    }
    */
    print('Mock: Visibility toggled to $isVisible');
  }

  @override
  Future<List<GeoPeerModel>> getNearbyPeers(double radiusKm, int limit) async {
    // API integration commented out for now
    /*
    try {
      final response = await apiService.get(
        '${ApiEndpoints.nearbyPeers}?radius_km=$radiusKm&limit=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> items = data['data']['items'] ?? [];
        return items.map((json) => GeoPeerModel.fromJson(json)).toList();
      }
    } catch (e) {
      print('Fetch peers error: $e');
    }
    */

    // Return Pure Mock Data
    print('Returning pure mock peers data');
    return [
      GeoPeerModel(
        id: 'mock_1',
        displayName: 'John Doe',
        profilePhotoUrl: 'https://i.pravatar.cc/150?u=mock_1',
        latitude: 23.0225 + 0.01,
        longitude: 72.5714 + 0.01,
        distanceKm: 1.5,
        designation: 'Founder',
        companyName: 'Tech Solutions',
        connectionStatus: 'connected',
      ),
      GeoPeerModel(
        id: 'mock_2',
        displayName: 'Jane Smith',
        profilePhotoUrl: 'https://i.pravatar.cc/150?u=mock_2',
        latitude: 23.0225 - 0.02,
        longitude: 72.5714 + 0.015,
        distanceKm: 3.2,
        designation: 'CEO',
        companyName: 'Innovation Hub',
        connectionStatus: 'pending',
      ),
      GeoPeerModel(
        id: 'mock_3',
        displayName: 'Mike Wilson',
        profilePhotoUrl: 'https://i.pravatar.cc/150?u=mock_3',
        latitude: 23.0225 + 0.005,
        longitude: 72.5714 - 0.03,
        distanceKm: 4.8,
        designation: 'Investor',
        companyName: 'Ventures X',
        connectionStatus: 'not_connected',
      ),
      GeoPeerModel(
        id: 'mock_4',
        displayName: 'Sarah Connor',
        profilePhotoUrl: 'https://i.pravatar.cc/150?u=mock_4',
        latitude: 23.0225 - 0.01,
        longitude: 72.5714 - 0.01,
        distanceKm: 2.1,
        designation: 'Managing Director',
        companyName: 'Global Unity',
        connectionStatus: 'connected',
      ),
    ];
  }
}
