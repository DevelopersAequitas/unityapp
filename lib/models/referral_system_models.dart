class ReferralMember {
  final String id;
  final String name;
  final String email;
  final String? businessName;
  final String? position;
  final DateTime registeredAt;
  final String referralCode;
  final int coins;
  final String rewardStatus;

  ReferralMember({
    required this.id,
    required this.name,
    required this.email,
    this.businessName,
    this.position,
    required this.registeredAt,
    required this.referralCode,
    required this.coins,
    required this.rewardStatus,
  });

  factory ReferralMember.fromJson(Map<String, dynamic> json) {
    return ReferralMember(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      businessName: json['business_name']?.toString(),
      position: json['position']?.toString(),
      registeredAt: DateTime.parse(json['registered_at']?.toString() ?? DateTime.now().toIso8601String()),
      referralCode: json['referral_code']?.toString() ?? '',
      coins: json['coins'] is int ? json['coins'] : int.tryParse(json['coins']?.toString() ?? '0') ?? 0,
      rewardStatus: json['reward_status']?.toString() ?? '',
    );
  }
}

class ReferralStats {
  final int totalReferrals;
  final int totalReferralCoins;
  final int grantedReferrals;
  final int pendingReferrals;

  ReferralStats({
    required this.totalReferrals,
    required this.totalReferralCoins,
    required this.grantedReferrals,
    required this.pendingReferrals,
  });

  factory ReferralStats.fromJson(Map<String, dynamic> json) {
    return ReferralStats(
      totalReferrals: json['total_referrals'] is int ? json['total_referrals'] : int.tryParse(json['total_referrals']?.toString() ?? '0') ?? 0,
      totalReferralCoins: json['total_referral_coins'] is int ? json['total_referral_coins'] : int.tryParse(json['total_referral_coins']?.toString() ?? '0') ?? 0,
      grantedReferrals: json['granted_referrals'] is int ? json['granted_referrals'] : int.tryParse(json['granted_referrals']?.toString() ?? '0') ?? 0,
      pendingReferrals: json['pending_referrals'] is int ? json['pending_referrals'] : int.tryParse(json['pending_referrals']?.toString() ?? '0') ?? 0,
    );
  }
}

class ReferralValidateResponse {
  final bool valid;
  final String? referralCode;
  final String? referrerName;
  final String? companyName;

  ReferralValidateResponse({
    required this.valid,
    this.referralCode,
    this.referrerName,
    this.companyName,
  });

  factory ReferralValidateResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    final referrer = data['referrer'] ?? {};
    return ReferralValidateResponse(
      valid: data['valid'] == true,
      referralCode: data['referral_code']?.toString(),
      referrerName: referrer['name']?.toString(),
      companyName: referrer['company_name']?.toString(),
    );
  }
}
