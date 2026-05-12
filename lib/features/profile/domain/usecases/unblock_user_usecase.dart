import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class UnblockUserUseCase {
  final ProfileRepository repository;

  UnblockUserUseCase(this.repository);

  Future<void> call(String userId) async {
    return await repository.unblockUser(userId);
  }
}
