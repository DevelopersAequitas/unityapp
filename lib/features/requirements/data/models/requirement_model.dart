import 'dart:convert';
import '../../domain/entities/requirement.dart';

class RequirementModel extends Requirement {
  RequirementModel({
    required super.id,
    super.postId,
    required super.subject,
    required super.description,
    required super.media,
    super.cityName,
    super.regionLabel,
    super.category,
    required super.status,
    required super.submittedAt,
    super.user,
  });

  factory RequirementModel.fromJson(Map<String, dynamic> json) {
    // Extract post_id if available
    String? postId = json['post_id']?.toString() ?? json['postId']?.toString();
    if (postId == null && json['post'] != null) {
      if (json['post'] is Map) {
        postId = json['post']['id']?.toString();
      } else if (json['post'] is String) {
        postId = json['post'];
      }
    }

    // Handle region_filter
    String? cityName;
    String? regionLabel;
    if (json['region_filter'] != null) {
      if (json['region_filter'] is Map) {
        cityName = json['region_filter']['city_name'];
        regionLabel = json['region_filter']['region_label'];
      } else if (json['region_filter'] is String && (json['region_filter'] as String).isNotEmpty) {
        try {
          final decoded = jsonDecode(json['region_filter']);
          cityName = decoded['city_name'];
          regionLabel = decoded['region_label'];
        } catch (_) {}
      }
    }

    // Handle category_filter
    String? category;
    if (json['category_filter'] != null) {
      if (json['category_filter'] is Map) {
        category = json['category_filter']['category'];
      } else if (json['category_filter'] is String && (json['category_filter'] as String).isNotEmpty) {
        try {
          final decoded = jsonDecode(json['category_filter']);
          category = decoded['category'];
        } catch (_) {}
      }
    }

    // Handle media - fixed to extract ID from map if necessary
    List<RequirementMedia> media = [];
    if (json['media'] != null) {
      Iterable? rawMedia;
      if (json['media'] is List) {
        rawMedia = json['media'];
      } else if (json['media'] is String && (json['media'] as String).isNotEmpty) {
        try {
          final decoded = jsonDecode(json['media']);
          if (decoded is List) rawMedia = decoded;
        } catch (_) {}
      }

      if (rawMedia != null) {
        media = rawMedia.map((e) {
          if (e is Map) {
            return RequirementMedia(
              id: e['id']?.toString() ?? '',
              url: e['url']?.toString(),
            );
          }
          return RequirementMedia(id: e.toString());
        }).toList();
      }
    }

    // Handle user
    RequirementUser? user;
    if (json['user'] != null && json['user'] is Map) {
      final userData = json['user'] as Map<String, dynamic>;
      user = RequirementUser(
        id: userData['id']?.toString() ?? userData['user_id']?.toString() ?? '',
        fullName: userData['full_name']?.toString() ?? userData['display_name']?.toString() ?? userData['user_name']?.toString() ?? 'Unknown User',
        avatar: userData['profile_photo_url']?.toString() ?? userData['avatar']?.toString(),
        isConnected: userData['is_connected'] == true || userData['is_connected'] == 1,
      );
    } else if (json['user_name'] != null || json['user_id'] != null) {
      user = RequirementUser(
        id: json['user_id']?.toString() ?? json['user_guid']?.toString() ?? json['id']?.toString() ?? '',
        fullName: json['user_name']?.toString() ?? 'Unknown User',
        avatar: json['profile_photo_url']?.toString() ?? json['avatar']?.toString(),
        isConnected: json['is_connected'] == true || json['is_connected'] == 1,
      );
    }

    return RequirementModel(
      id: json['id'] ?? '',
      postId: postId,
      subject: json['subject'] ?? '',
      description: json['description'] ?? '',
      media: media,
      cityName: cityName,
      regionLabel: regionLabel,
      category: category,
      status: json['status'] ?? 'open',
      submittedAt: json['submitted_at'] ?? json['created_at'] ?? '',
      user: user,
    );
  }
}
