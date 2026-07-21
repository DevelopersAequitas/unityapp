import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';

class TopIntroducerModel extends TopIntroducerEntity {
  const TopIntroducerModel({
    required super.id,
    required super.name,
    required super.firstName,
    required super.lastName,
    super.city,
    super.business,
    required super.totalLifeImpact,
    super.profilePhotoImage,
    super.designation,
    super.level4Category,
    super.isBookmark,
    required super.rank,
    required super.introducedMembersCount,
  });

  factory TopIntroducerModel.fromJson(Map<String, dynamic> json) {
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

    final firstName = json['first_name']?.toString() ?? '';
    final lastName = json['last_name']?.toString() ?? '';
    final rawName = json['name']?.toString() ?? json['display_name']?.toString();
    final nameStr = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : '$firstName $lastName'.trim();

    return TopIntroducerModel(
      id: json['id']?.toString() ?? '',
      name: nameStr,
      firstName: firstName,
      lastName: lastName,
      city: json['city']?.toString(),
      business: json['business']?.toString() ?? json['company_name']?.toString(),
      totalLifeImpact: (json['total_life_impact'] as num?)?.toInt() ?? 0,
      profilePhotoImage: photoUrl,
      designation: json['designation']?.toString(),
      level4Category: json['level4_category']?.toString(),
      isBookmark: json['is_bookmark'] == true,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      introducedMembersCount:
          (json['introduced_members_count'] as num?)?.toInt() ?? 0,
    );
  }
}
