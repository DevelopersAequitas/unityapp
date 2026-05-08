import 'package:unity/features/geo_nearby/domain/repositories/geo_nearby_repository.dart';

class ToggleGeoVisibilityUseCase {
  final GeoNearbyRepository repository;

  ToggleGeoVisibilityUseCase(this.repository);

  Future<void> call(bool isVisible) async {
    return await repository.toggleVisibility(isVisible);
  }
}
