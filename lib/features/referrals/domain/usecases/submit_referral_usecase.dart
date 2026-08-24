import '../repositories/referral_repository.dart';

class SubmitReferralUseCase {
  final ReferralRepository repository;

  const SubmitReferralUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String toUserId,
    required String referralType,
    required String referralDate,
    required String referralOf,
    required String phone,
    String? email,
    String? address,
    required int hotValue,
    String? remarks,
  }) {
    return repository.submitReferral(
      toUserId: toUserId,
      referralType: referralType,
      referralDate: referralDate,
      referralOf: referralOf,
      phone: phone,
      email: email,
      address: address,
      hotValue: hotValue,
      remarks: remarks,
    );
  }
}
