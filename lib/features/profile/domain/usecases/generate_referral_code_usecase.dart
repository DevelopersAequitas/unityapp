import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GenerateReferralCodeUseCase {
  final ProfileRepository repository;
  GenerateReferralCodeUseCase(this.repository);

  Future<String?> call() async {
    return await repository.generateReferralCode();
  }
}
