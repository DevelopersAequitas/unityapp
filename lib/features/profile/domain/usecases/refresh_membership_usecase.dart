import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class RefreshMembershipUseCase {
  final ProfileRepository repository;
  RefreshMembershipUseCase(this.repository);

  Future<void> call() async {
    await repository.refreshMembership();
  }
}
