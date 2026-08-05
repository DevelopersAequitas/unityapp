class ReferralModel {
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
  final String otherUserName; // The name of the other user (given or received)
  final bool isGiven; // true if this is a referral given by current user
  final String? otherUserProfilePhotoUrl; // Profile photo URL of the other user
  final int? statusId;
  final String? status;

  ReferralModel({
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

  String get formattedDate {
    final now = DateTime.now();
    try {
      final createdDate = DateTime.parse(createdAt.toString());
      final today = DateTime(now.year, now.month, now.day);
      final createdDay = DateTime(createdDate.year, createdDate.month, createdDate.day);
      
      if (createdDay == today) {
        return 'Today';
      } else if (createdDay == today.subtract(const Duration(days: 1))) {
        return 'Yesterday';
      } else {
        final difference = now.difference(createdDate);
        if (difference.inDays < 7) {
          return '${difference.inDays} days ago';
        } else if (difference.inDays < 30) {
          final weeks = (difference.inDays / 7).floor();
          return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
        } else if (difference.inDays < 365) {
          final months = (difference.inDays / 30).floor();
          return months == 1 ? '1 month ago' : '$months months ago';
        } else {
          return '${createdDate.day}/${createdDate.month}/${createdDate.year}';
        }
      }
    } catch (e) {
      return 'Recently';
    }
  }

  String get formattedReferralDate {
    try {
      final date = DateTime.parse(referralDate);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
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


