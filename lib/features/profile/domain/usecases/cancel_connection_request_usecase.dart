import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class CancelConnectionRequestUseCase {
  final ProfileRepository repository;

  CancelConnectionRequestUseCase(this.repository);

  Future<void> call(String userId) async {
    return await repository.cancelConnectionRequest(userId);
  }
}
