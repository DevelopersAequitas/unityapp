import 'package:unity/features/peers/domain/repositories/peers_repository.dart';

class GetFollowingUserIdsUseCase {
  final PeersRepository repository;

  GetFollowingUserIdsUseCase(this.repository);

  Future<Set<String>> call() async {
    return await repository.getFollowingUserIds();
  }
}
