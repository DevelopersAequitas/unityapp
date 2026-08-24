class Referral {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String referralType;
  final String referralDate;
  final String referralOf;
  final String phone;
  final String email;
  final String address;
  final int hotValue;
  final String remarks;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String otherUserName;
  final bool isGiven;
  final String? otherUserProfilePhotoUrl;
  final int? statusId;
  final String? status;

  const Referral({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.referralType,
    required this.referralDate,
    required this.referralOf,
    required this.phone,
    required this.email,
    required this.address,
    required this.hotValue,
    required this.remarks,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.otherUserName,
    required this.isGiven,
    this.otherUserProfilePhotoUrl,
    this.statusId,
    this.status,
  });

  String get formattedReferralDate {
    try {
      final date = DateTime.parse(referralDate);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return referralDate;
    }
  }

  String get referralTypeDisplay {
    switch (referralType) {
      case 'customer_referral':
        return 'Customer Referral';
      case 'b2b_referral':
        return 'B2B Referral';
      case 'b2g_referral':
        return 'B2G Referral';
      case 'collaborative_projects':
        return 'Collaborative Projects';
      case 'referral_partnerships':
        return 'Referral Partnerships';
      case 'vendor_referrals':
        return 'Vendor Referrals';
      case 'others':
        return 'Others';
      default:
        return referralType.replaceAll('_', ' ').split(' ').map((word) {
          return word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1);
        }).join(' ');
    }
  }
}
