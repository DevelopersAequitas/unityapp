import '../../domain/entities/referral_stats.dart';

class ReferralStatsModel extends ReferralStats {
  const ReferralStatsModel({
    required super.givenCount,
    required super.receivedCount,
  });

  factory ReferralStatsModel.fromJson(Map<String, dynamic> json) {
    int given = 0;
    int received = 0;

    final counts = json['counts'];
    if (counts is Map) {
      given = counts['referrals_given'] is int
          ? counts['referrals_given'] as int
          : int.tryParse(counts['referrals_given']?.toString() ?? '') ?? 0;
      received = counts['referrals_received'] is int
          ? counts['referrals_received'] as int
          : int.tryParse(counts['referrals_received']?.toString() ?? '') ?? 0;
    }

    return ReferralStatsModel(
      givenCount: given,
      receivedCount: received,
    );
  }
}
