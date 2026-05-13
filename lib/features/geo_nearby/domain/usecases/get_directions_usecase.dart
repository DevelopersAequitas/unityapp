import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/features/geo_nearby/domain/repositories/geo_nearby_repository.dart';

class GetDirectionsUseCase {
  final GeoNearbyRepository repository;

  GetDirectionsUseCase(this.repository);

  Future<List<LatLng>> call({
    required LatLng origin,
    required LatLng destination,
  }) async {
    return await repository.getDirections(origin, destination);
  }
}
