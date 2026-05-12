import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class RemoveConnectionUseCase {
  final ProfileRepository repository;

  RemoveConnectionUseCase(this.repository);

  Future<void> call(String userId) async {
    return await repository.removeConnection(userId);
  }
}
