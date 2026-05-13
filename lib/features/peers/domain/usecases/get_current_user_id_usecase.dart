import 'package:unity/features/peers/domain/repositories/peers_repository.dart';

class GetCurrentUserIdUseCase {
  final PeersRepository repository;

  GetCurrentUserIdUseCase(this.repository);

  Future<String?> call() async {
    return await repository.getCurrentUserId();
  }
}
