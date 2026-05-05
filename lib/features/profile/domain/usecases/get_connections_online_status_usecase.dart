import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetConnectionsOnlineStatusUseCase {
  final ProfileRepository repository;
  GetConnectionsOnlineStatusUseCase(this.repository);

  Future<List<Map<String, dynamic>>> call() async {
    return await repository.getConnectionsOnlineStatus();
  }
}
