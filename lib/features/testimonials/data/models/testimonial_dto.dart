import 'package:unity/core/constants/api_endpoints.dart';
import '../../domain/entities/testimonial.dart';

class TestimonialDto extends Testimonial {
  const TestimonialDto({
    required super.id,
    required super.fromUserId,
    required super.toUserId,
    required super.content,
    super.media,
    required super.createdAt,
    required super.updatedAt,
    required super.otherUserName,
    required super.isGiven,
    super.otherUserProfilePhotoUrl,
  });

  factory TestimonialDto.fromJson(Map<String, dynamic> json, bool isGiven) {
    final id = json['id']?.toString() ?? '';
    final fromUserId = json['from_user_id']?.toString() ?? '';
    final toUserId = json['to_user_id']?.toString() ?? '';
    final content = json['content']?.toString() ?? '';
    final media = json['media']?.toString();

    final createdAtStr = json['created_at']?.toString() ?? '';
    final updatedAtStr = json['updated_at']?.toString() ?? '';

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

    final otherUserName = json['other_user_name']?.toString() ?? 'Unknown';

    // Extract profile photo URL - try multiple field names and nested structures
    String? otherUserProfilePhotoUrl;

    if (json.containsKey('other_user_profile_photo_url')) {
      final value = json['other_user_profile_photo_url'];
      if (value != null) {
        final urlStr = value.toString().trim();
        if (urlStr.isNotEmpty && urlStr != 'null') {
          otherUserProfilePhotoUrl = urlStr;
        }
      }
    }

    if (otherUserProfilePhotoUrl == null || otherUserProfilePhotoUrl.isEmpty) {
      final altFields = [
        'other_user_profile_photo',
        'profile_photo_url',
        'avatar_url',
        'photo_url',
      ];
      for (final field in altFields) {
        if (json.containsKey(field)) {
          final value = json[field];
          if (value != null) {
            final urlStr = value.toString().trim();
            if (urlStr.isNotEmpty && urlStr != 'null') {
              otherUserProfilePhotoUrl = urlStr;
              break;
            }
          }
        }
      }
    }

    if ((otherUserProfilePhotoUrl == null ||
            otherUserProfilePhotoUrl.isEmpty) &&
        json.containsKey('other_user') &&
        json['other_user'] is Map) {
      final otherUser = json['other_user'] as Map<String, dynamic>;
      if (otherUser.containsKey('profile_photo_url')) {
        final value = otherUser['profile_photo_url'];
        if (value != null) {
          final urlStr = value.toString().trim();
          if (urlStr.isNotEmpty && urlStr != 'null') {
            otherUserProfilePhotoUrl = urlStr;
          }
        }
      }
    }

    if (otherUserProfilePhotoUrl != null) {
      otherUserProfilePhotoUrl = otherUserProfilePhotoUrl.trim();
      if (otherUserProfilePhotoUrl.isEmpty ||
          otherUserProfilePhotoUrl == 'null' ||
          otherUserProfilePhotoUrl == 'Null') {
        otherUserProfilePhotoUrl = null;
      }
    }

    if (otherUserProfilePhotoUrl != null &&
        otherUserProfilePhotoUrl.isNotEmpty &&
        !otherUserProfilePhotoUrl.startsWith('http://') &&
        !otherUserProfilePhotoUrl.startsWith('https://')) {
      otherUserProfilePhotoUrl =
          '${ApiEndpoints.baseUrl}/files/$otherUserProfilePhotoUrl';
    }

    return TestimonialDto(
      id: id,
      fromUserId: fromUserId,
      toUserId: toUserId,
      content: content,
      media: media,
      createdAt: createdAt,
      updatedAt: updatedAt,
      otherUserName: otherUserName,
      isGiven: isGiven,
      otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
    );
  }
}
