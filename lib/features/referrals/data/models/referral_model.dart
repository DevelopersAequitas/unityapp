import 'package:unity/core/constants/api_endpoints.dart';
import '../../domain/entities/referral.dart';

class ReferralModel extends Referral {
  const ReferralModel({
    required super.id,
    required super.fromUserId,
    required super.toUserId,
    required super.referralType,
    required super.referralDate,
    required super.referralOf,
    required super.phone,
    required super.email,
    required super.address,
    required super.hotValue,
    required super.remarks,
    required super.isDeleted,
    required super.createdAt,
    required super.updatedAt,
    super.deletedAt,
    required super.otherUserName,
    required super.isGiven,
    super.otherUserProfilePhotoUrl,
    super.statusId,
    super.status,
  });

  factory ReferralModel.fromJson(Map<String, dynamic> item, {required bool isGiven}) {
    final id = item['id']?.toString() ?? '';
    final fromUserId = item['from_user_id']?.toString() ?? '';
    final toUserId = item['to_user_id']?.toString() ?? '';
    final referralType = item['referral_type']?.toString() ?? '';
    final referralDate = item['referral_date']?.toString() ?? '';
    final referralOf = item['referral_of']?.toString() ?? '';
    final phone = item['phone']?.toString() ?? '';
    final email = item['email']?.toString() ?? '';
    final address = item['address']?.toString() ?? '';
    final hotValue = item['hot_value'] is int
        ? item['hot_value'] as int
        : (item['hot_value'] is String
            ? int.tryParse(item['hot_value']) ?? 0
            : 0);
    final remarks = item['remarks']?.toString() ?? '';
    final isDeleted = item['is_deleted'] == true;

    final createdAtStr = item['created_at']?.toString() ?? '';
    final updatedAtStr = item['updated_at']?.toString() ?? '';

    DateTime createdAt;
    try {
      createdAt = DateTime.parse(createdAtStr);
    } catch (_) {
      createdAt = DateTime.now();
    }

    DateTime updatedAt;
    try {
      updatedAt = DateTime.parse(updatedAtStr);
    } catch (_) {
      updatedAt = DateTime.now();
    }

    DateTime? deletedAt;
    if (item['deleted_at'] != null) {
      try {
        deletedAt = DateTime.parse(item['deleted_at'].toString());
      } catch (_) {
        deletedAt = null;
      }
    }

    final otherUserName = item['other_user_name']?.toString() ?? 'Unknown';

    String? otherUserProfilePhotoUrl;
    if (item.containsKey('other_user_profile_photo_url')) {
      final value = item['other_user_profile_photo_url'];
      if (value != null) {
        final urlStr = value.toString().trim();
        if (urlStr.isNotEmpty && urlStr != 'null') {
          otherUserProfilePhotoUrl = urlStr;
        }
      }
    }

    if (otherUserProfilePhotoUrl != null &&
        otherUserProfilePhotoUrl.trim().isEmpty) {
      otherUserProfilePhotoUrl = null;
    }

    if (otherUserProfilePhotoUrl != null &&
        otherUserProfilePhotoUrl.isNotEmpty &&
        !otherUserProfilePhotoUrl.startsWith('http://') &&
        !otherUserProfilePhotoUrl.startsWith('https://')) {
      otherUserProfilePhotoUrl =
          '${ApiEndpoints.baseUrl}/files/$otherUserProfilePhotoUrl';
    }

    final statusId = item['status_id'] is int
        ? item['status_id'] as int
        : (item['status_id'] is String
            ? int.tryParse(item['status_id'].toString())
            : null);

    String? status;
    if (item['status'] != null) {
      if (item['status'] is Map) {
        status = item['status']['name']?.toString();
      } else {
        status = item['status']?.toString();
      }
    }

    return ReferralModel(
      id: id,
      fromUserId: fromUserId,
      toUserId: toUserId,
      referralType: referralType,
      referralDate: referralDate,
      referralOf: referralOf,
      phone: phone,
      email: email,
      address: address,
      hotValue: hotValue,
      remarks: remarks,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
      otherUserName: otherUserName,
      isGiven: isGiven,
      otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
      statusId: statusId,
      status: status,
    );
  }
}
