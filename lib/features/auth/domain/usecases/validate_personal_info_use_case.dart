import 'package:unity/core/utils/result.dart';
import 'package:unity/features/auth/domain/repositories/auth_repository.dart';

class ValidatePersonalInfoUseCase {
  final AuthRepository repository;

  ValidatePersonalInfoUseCase(this.repository);

  Future<Result<Map<String, dynamic>>> call({
    required String email,
    required String phone,
  }) async {
    return await repository.validatePersonalInfo(
      email: email,
      phone: phone,
    );
  }
}
