import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class UpdateProfileUseCase {
  final ProfileRepository repository;

  UpdateProfileUseCase(this.repository);

  Future<void> call({
    ProfileEntity? profile,
    Map<String, dynamic>? data,
  }) async {
    return await repository.updateProfile(
      profile: profile,
      data: data,
    );
  }
}
