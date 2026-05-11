import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class BlockUserUseCase {
  final ProfileRepository repository;

  BlockUserUseCase(this.repository);

  Future<void> call(String userId) async {
    return await repository.blockUser(userId);
  }
}
