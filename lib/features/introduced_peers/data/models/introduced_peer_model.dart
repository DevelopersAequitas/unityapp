import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';

class IntroducedPeerModel extends IntroducedPeerEntity {
  const IntroducedPeerModel({
    required super.id,
    required super.publicProfileSlug,
    required super.firstName,
    required super.lastName,
    required super.displayName,
    required super.companyName,
    required super.designation,
    required super.email,
    super.phone,
    super.introducedBy,
    super.introducedByUser,
    super.city,
    required super.membershipStatusLabel,
    required super.coinsBalance,
    required super.totalLifeImpact,
    super.profilePhotoUrl,
    super.level4Category,
    super.activeCircleName,
    super.createdAt,
    super.isPendingApproval,
  });

  factory IntroducedPeerModel.fromJson(Map<String, dynamic> json) {
    String? photoUrl;
    if (json['profile_photo_image'] != null &&
        json['profile_photo_image'].toString().trim().isNotEmpty) {
      photoUrl = json['profile_photo_image'].toString().trim();
    } else if (json['profile_photo_url'] != null &&
        json['profile_photo_url'].toString().trim().isNotEmpty) {
      photoUrl = json['profile_photo_url'].toString().trim();
    }

    if (photoUrl != null &&
        photoUrl.isNotEmpty &&
        !photoUrl.startsWith('http://') &&
        !photoUrl.startsWith('https://')) {
      photoUrl = '${ApiEndpoints.baseUrl}/files/$photoUrl';
    }

    IntroducedByUserEntity? introducedUser;
    if (json['introduced_by_user'] is Map<String, dynamic>) {
      final userMap = json['introduced_by_user'] as Map<String, dynamic>;
      String? userPhoto = userMap['profile_photo_url']?.toString().trim();
      if (userPhoto != null &&
          userPhoto.isNotEmpty &&
          !userPhoto.startsWith('http://') &&
          !userPhoto.startsWith('https://')) {
        userPhoto = '${ApiEndpoints.baseUrl}/files/$userPhoto';
      }
      introducedUser = IntroducedByUserEntity(
        id: userMap['id']?.toString() ?? '',
        name: userMap['name']?.toString() ?? '',
        profilePhotoUrl: userPhoto,
      );
    }

    DateTime? createdDate;
    if (json['created_at'] != null) {
      try {
        createdDate = DateTime.parse(json['created_at'].toString());
      } catch (_) {}
    }

    String? activeCircle;
    if (json['active_circle'] is Map<String, dynamic>) {
      activeCircle = json['active_circle']['name']?.toString();
    }

    String? cityVal;
    if (json['city'] != null) {
      cityVal = json['city'].toString();
    } else if (json['city_of_residence'] is Map) {
      cityVal = json['city_of_residence']['name']?.toString();
    }

    final firstName = json['first_name']?.toString() ?? '';
    final lastName = json['last_name']?.toString() ?? '';
    final rawName = json['name']?.toString() ?? json['display_name']?.toString();
    final displayName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : '$firstName $lastName'.trim();

    final companyName = json['business']?.toString() ??
        json['business_name']?.toString() ??
        json['company_name']?.toString() ??
        '';

    return IntroducedPeerModel(
      id: json['id']?.toString() ?? '',
      publicProfileSlug: json['public_profile_slug']?.toString() ?? '',
      firstName: firstName,
      lastName: lastName,
      displayName: displayName,
      companyName: companyName,
      designation: json['designation']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      introducedBy: json['introduced_by']?.toString(),
      introducedByUser: introducedUser,
      city: cityVal,
      membershipStatusLabel:
          json['membership_status_label']?.toString() ?? 'Global Peer',
      coinsBalance: (json['coins_balance'] as num?)?.toInt() ?? 0,
      totalLifeImpact: (json['total_life_impact'] as num?)?.toInt() ??
          (json['life_impacted_count'] as num?)?.toInt() ??
          0,
      profilePhotoUrl: photoUrl,
      level4Category: json['level4_category']?.toString(),
      activeCircleName: activeCircle,
      createdAt: createdDate,
      isPendingApproval: json['is_pending_approval'] == true ||
          json['status'] == 'pending',
    );
  }
}
