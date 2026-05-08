import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class UpdateOnlineStatusUseCase {
  final ProfileRepository repository;
  UpdateOnlineStatusUseCase(this.repository);

  Future<void> call(bool isOnline) async {
    await repository.updateOnlineStatus(isOnline);
  }
}
