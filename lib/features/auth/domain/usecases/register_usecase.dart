import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/domain/entities/register_params.dart';
import 'package:unity/features/auth/domain/repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase(this.repository);

  Future<Result<bool>> call(RegisterParams params) async {
    return await repository.register(params);
  }
}
