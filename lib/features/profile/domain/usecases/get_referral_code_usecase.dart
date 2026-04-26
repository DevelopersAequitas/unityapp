import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetReferralCodeUseCase {
  final ProfileRepository repository;
  GetReferralCodeUseCase(this.repository);

  Future<String?> call() async {
    return await repository.getReferralCode();
  }
}
