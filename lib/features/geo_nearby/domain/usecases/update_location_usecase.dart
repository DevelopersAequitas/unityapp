import 'package:unity/features/geo_nearby/domain/repositories/geo_nearby_repository.dart';

class UpdateLocationUseCase {
  final GeoNearbyRepository repository;

  UpdateLocationUseCase(this.repository);

  Future<void> call(double latitude, double longitude) async {
    return await repository.updateLocation(latitude, longitude);
  }
}
