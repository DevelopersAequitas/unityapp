import 'package:unity/models/post_model.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetUserPostsUseCase {
  final ProfileRepository repository;
  GetUserPostsUseCase(this.repository);

  Future<List<PostModel>> call(String id, {bool isOwnProfile = false}) async {
    return await repository.getUserPosts(id, isOwnProfile: isOwnProfile);
  }
}
