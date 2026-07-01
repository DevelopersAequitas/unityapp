import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/features/geo_nearby/data/datasources/geo_nearby_remote_data_source.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
import 'package:unity/features/geo_nearby/domain/repositories/geo_nearby_repository.dart';

class GeoNearbyRepositoryImpl implements GeoNearbyRepository {
  final GeoNearbyRemoteDataSource remoteDataSource;

  GeoNearbyRepositoryImpl(this.remoteDataSource);

  @override
  Future<void> updateLocation(double latitude, double longitude) async {
    return await remoteDataSource.updateLocation(latitude, longitude);
  }

  @override
  Future<void> toggleVisibility(bool isVisible) async {
    return await remoteDataSource.toggleVisibility(isVisible);
  }

  @override
  Future<List<GeoPeer>> getNearbyPeers(double? radiusKm, int limit) async {
    return await remoteDataSource.getNearbyPeers(radiusKm, limit);
  }

  @override
  Future<List<LatLng>> getDirections(LatLng origin, LatLng destination) async {
    return await remoteDataSource.getDirections(origin, destination);
  }
}
