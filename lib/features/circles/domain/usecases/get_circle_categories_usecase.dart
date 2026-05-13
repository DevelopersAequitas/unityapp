import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import '../repositories/circle_repository.dart';

class GetCircleCategoriesUseCase {
  final CircleRepository repository;

  GetCircleCategoriesUseCase(this.repository);

  Future<List<CircleCategoryEntity>> call(String circleId) async {
    return await repository.getAvailableCategories(circleId);
  }
}
