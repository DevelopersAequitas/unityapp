import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetProfileViewsUseCase {
  final ProfileRepository repository;

  GetProfileViewsUseCase(this.repository);

  Future<ProfileViewsResponseEntity> call({int page = 1, int perPage = 15}) async {
    return await repository.getProfileViews(page: page, perPage: perPage);
  }
}
