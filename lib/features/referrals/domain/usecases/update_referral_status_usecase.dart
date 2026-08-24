import '../repositories/referral_repository.dart';

class UpdateReferralStatusUseCase {
  final ReferralRepository repository;

  const UpdateReferralStatusUseCase(this.repository);

  Future<void> call({
    required String referralId,
    required int statusId,
  }) {
    return repository.updateReferralStatus(
      referralId: referralId,
      statusId: statusId,
    );
  }
}
