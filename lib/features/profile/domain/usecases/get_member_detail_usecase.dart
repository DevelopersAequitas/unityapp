import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetMemberDetailUseCase {
  final ProfileRepository repository;
  GetMemberDetailUseCase(this.repository);

  Future<ProfileEntity> call(String id) async {
    return await repository.getMemberDetail(id);
  }
}
