import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/domain/repositories/auth_repository.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

class GetMainCategoriesUseCase {
  final AuthRepository repository;

  GetMainCategoriesUseCase(this.repository);

  Future<Result<List<CategoryModel>>> call() {
    return repository.getMainCategories();
  }
}
