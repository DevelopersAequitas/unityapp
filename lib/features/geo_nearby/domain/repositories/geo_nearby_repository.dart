import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';

abstract class GeoNearbyRepository {
  Future<void> updateLocation(double latitude, double longitude);
  Future<void> toggleVisibility(bool isVisible);
  Future<List<GeoPeer>> getNearbyPeers(double radiusKm, int limit);
}
