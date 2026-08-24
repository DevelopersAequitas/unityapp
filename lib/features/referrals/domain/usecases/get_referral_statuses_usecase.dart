import '../entities/referral_status_option.dart';
import '../repositories/referral_repository.dart';

class GetReferralStatusesUseCase {
  final ReferralRepository repository;

  const GetReferralStatusesUseCase(this.repository);

  Future<List<ReferralStatusOption>> call() {
    return repository.getReferralStatuses();
  }
}
