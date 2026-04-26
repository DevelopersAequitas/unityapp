import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetCachedProfileUseCase {
  final ProfileRepository repository;
  GetCachedProfileUseCase(this.repository);

  ProfileEntity? call() {
    return repository.getCachedProfile();
  }
}
