import '../entities/referral.dart';
import '../repositories/referral_repository.dart';

class GetReferralsUseCase {
  final ReferralRepository repository;

  const GetReferralsUseCase(this.repository);

  Future<List<Referral>> call({required String filter}) {
    return repository.getReferrals(filter: filter);
  }
}
