import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import '../repositories/circle_repository.dart';

class GetSubCategoriesUseCase {
  final CircleRepository repository;

  GetSubCategoriesUseCase(this.repository);

  Future<List<CircleCategoryEntity>> call(int categoryId) async {
    return await repository.getSubCategories(categoryId);
  }
}
