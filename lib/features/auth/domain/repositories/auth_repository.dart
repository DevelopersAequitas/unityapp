import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/domain/entities/register_params.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

abstract class AuthRepository {
  Future<Result<bool>> register(RegisterParams params);
  Future<Result<Map<String, dynamic>>> validatePersonalInfo({
    required String email,
    required String phone,
  });
  Future<Result<List<CategoryModel>>> getMainCategories();
  Future<Result<List<CategoryModel>>> getSubCategories(int mainCategoryId);
}
