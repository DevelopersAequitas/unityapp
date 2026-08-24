import 'package:unity/utils/media_url_utils.dart';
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
    String fromUserId = json['from_user_id']?.toString() ?? '';
    String toUserId = json['to_user_id']?.toString() ?? '';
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
      updatedAt = createdAt;
    }

    String otherUserName = json['other_user_name']?.toString() ?? '';

    // Extract profile photo URL - try multiple field names and nested structures
    String? otherUserProfilePhotoUrl;

    // Check given_by map (from /users/{id}/testimonials endpoint)
    if (json.containsKey('given_by') && json['given_by'] is Map) {
      final givenBy = json['given_by'] as Map<String, dynamic>;
      if (fromUserId.isEmpty) {
        fromUserId = givenBy['id']?.toString() ?? '';
      }
      if (otherUserName.isEmpty || otherUserName == 'Unknown') {
        otherUserName = givenBy['name']?.toString() ??
            givenBy['display_name'] ??
            givenBy['userName'] ??
            '';
      }
      final photo = givenBy['profile_photo'] ??
          givenBy['profile_photo_url'] ??
          givenBy['avatar'] ??
          givenBy['avatar_url'];
      if (photo != null) {
        final urlStr = photo.toString().trim();
        if (urlStr.isNotEmpty && urlStr != 'null') {
          otherUserProfilePhotoUrl = urlStr;
        }
      }
    }

    // Check given_to map (if ever present)
    if (json.containsKey('given_to') && json['given_to'] is Map) {
      final givenTo = json['given_to'] as Map<String, dynamic>;
      if (toUserId.isEmpty) {
        toUserId = givenTo['id']?.toString() ?? '';
      }
      if (isGiven && (otherUserName.isEmpty || otherUserName == 'Unknown')) {
        otherUserName = givenTo['name']?.toString() ??
            givenTo['display_name'] ??
            givenTo['userName'] ??
            '';
      }
      if (isGiven && otherUserProfilePhotoUrl == null) {
        final photo = givenTo['profile_photo'] ??
            givenTo['profile_photo_url'] ??
            givenTo['avatar'] ??
            givenTo['avatar_url'];
        if (photo != null) {
          final urlStr = photo.toString().trim();
          if (urlStr.isNotEmpty && urlStr != 'null') {
            otherUserProfilePhotoUrl = urlStr;
          }
        }
      }
    }

    if (otherUserName.isEmpty || otherUserName == 'Unknown') {
      otherUserName = json['user_name']?.toString() ??
          json['name'] ??
          json['display_name'] ??
          'Peer Member';
    }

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
        'profile_photo',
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
      if (otherUser.containsKey('profile_photo_url') ||
          otherUser.containsKey('profile_photo')) {
        final value = otherUser['profile_photo_url'] ?? otherUser['profile_photo'];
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
      } else {
        otherUserProfilePhotoUrl =
            MediaUrlUtils.resolveMediaUrl(otherUserProfilePhotoUrl);
      }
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
