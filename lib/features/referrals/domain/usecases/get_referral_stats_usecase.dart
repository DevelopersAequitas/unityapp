import '../entities/referral_stats.dart';
import '../repositories/referral_repository.dart';

class GetReferralStatsUseCase {
  final ReferralRepository repository;

  const GetReferralStatsUseCase(this.repository);

  Future<ReferralStats> call(String userId) {
    return repository.getReferralStats(userId);
  }
}
