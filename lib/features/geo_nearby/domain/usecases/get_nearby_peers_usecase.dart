import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
import 'package:unity/features/geo_nearby/domain/repositories/geo_nearby_repository.dart';

class GetNearbyPeersUseCase {
  final GeoNearbyRepository repository;

  GetNearbyPeersUseCase(this.repository);

  Future<List<GeoPeer>> call({double radiusKm = 10.0, int limit = 50}) async {
    return await repository.getNearbyPeers(radiusKm, limit);
  }
}
