import 'package:unity/core/error/failures.dart';
import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:unity/features/auth/domain/entities/register_params.dart';
import 'package:unity/features/auth/domain/repositories/auth_repository.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  @override
  Future<Result<bool>> register(RegisterParams params) async {
    try {
      final success = await remoteDataSource.register(params);
      return Success(success);
    } catch (e) {
      return Error(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<Map<String, dynamic>>> validatePersonalInfo({
    required String email,
    required String phone,
  }) async {
    try {
      final result = await remoteDataSource.validatePersonalInfo(
        email: email,
        phone: phone,
      );
      return Success(result);
    } catch (e) {
      return Error(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<CategoryModel>>> getMainCategories() async {
    try {
      final categories = await remoteDataSource.getMainCategories();
      return Success(categories);
    } catch (e) {
      return Error(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<CategoryModel>>> getSubCategories(int mainCategoryId) async {
    try {
      final subCategories = await remoteDataSource.getSubCategories(mainCategoryId);
      return Success(subCategories);
    } catch (e) {
      return Error(ServerFailure(e.toString()));
    }
  }
}
