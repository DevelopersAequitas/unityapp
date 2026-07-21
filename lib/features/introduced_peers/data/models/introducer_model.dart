import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';

class IntroducerModel extends IntroducerEntity {
  const IntroducerModel({
    required super.id,
    required super.publicProfileSlug,
    required super.firstName,
    required super.lastName,
    required super.displayName,
    required super.companyName,
    required super.designation,
    required super.email,
    super.phone,
    super.city,
    required super.membershipStatusLabel,
    super.profilePhotoUrl,
    super.level4Category,
  });

  factory IntroducerModel.fromJson(Map<String, dynamic> json) {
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
    final displayName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : '$firstName $lastName'.trim();

    final companyName = json['business']?.toString() ??
        json['business_name']?.toString() ??
        json['company_name']?.toString() ??
        '';

    return IntroducerModel(
      id: json['id']?.toString() ?? '',
      publicProfileSlug: json['public_profile_slug']?.toString() ?? '',
      firstName: firstName,
      lastName: lastName,
      displayName: displayName,
      companyName: companyName,
      designation: json['designation']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      city: json['city']?.toString(),
      membershipStatusLabel:
          json['membership_status_label']?.toString() ?? 'Global Peer',
      profilePhotoUrl: photoUrl,
      level4Category: json['level4_category']?.toString(),
    );
  }
}
