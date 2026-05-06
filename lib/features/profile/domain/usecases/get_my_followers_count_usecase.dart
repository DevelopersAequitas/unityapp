import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetMyFollowersCountUseCase {
  final ProfileRepository repository;

  GetMyFollowersCountUseCase(this.repository);

  Future<int> call() async {
    return await repository.getMyFollowersCount();
  }
}
