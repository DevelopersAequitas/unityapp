import '../entities/referral.dart';
import '../entities/referral_stats.dart';
import '../entities/referral_status_option.dart';

abstract class ReferralRepository {
  Future<List<Referral>> getReferrals({required String filter});
  Future<ReferralStats> getReferralStats(String userId);
  Future<List<ReferralStatusOption>> getReferralStatuses();
  Future<Map<String, dynamic>> submitReferral({
    required String toUserId,
    required String referralType,
    required String referralDate,
    required String referralOf,
    required String phone,
    String? email,
    String? address,
    required int hotValue,
    String? remarks,
  });
  Future<void> updateReferralStatus({
    required String referralId,
    required int statusId,
  });
}
