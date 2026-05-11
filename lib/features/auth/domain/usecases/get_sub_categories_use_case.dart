import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/domain/repositories/auth_repository.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

class GetSubCategoriesUseCase {
  final AuthRepository repository;

  GetSubCategoriesUseCase(this.repository);

  Future<Result<List<CategoryModel>>> call(int mainCategoryId) {
    return repository.getSubCategories(mainCategoryId);
  }
}
