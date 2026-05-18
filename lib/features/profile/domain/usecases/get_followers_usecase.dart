import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetFollowersUseCase {
  final ProfileRepository repository;

  GetFollowersUseCase(this.repository);

  Future<FollowerResponseEntity> call(String userId) async {
    return await repository.getFollowers(userId);
  }
}
