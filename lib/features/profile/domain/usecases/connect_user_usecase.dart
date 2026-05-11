import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class ConnectUserUseCase {
  final ProfileRepository repository;

  ConnectUserUseCase(this.repository);

  Future<void> call(String userId) async {
    return await repository.connectUser(userId);
  }
}
