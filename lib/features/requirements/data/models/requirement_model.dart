import 'dart:convert';
import '../../domain/entities/requirement.dart';

class RequirementModel extends Requirement {
  RequirementModel({
    required super.id,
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
        id: userData['id']?.toString() ?? '',
        fullName: userData['full_name']?.toString() ?? userData['display_name']?.toString() ?? 'Unknown User',
        avatar: userData['profile_photo_url']?.toString() ?? userData['avatar']?.toString(),
        isConnected: userData['is_connected'] == true || userData['is_connected'] == 1,
      );
    }

    return RequirementModel(
      id: json['id'] ?? '',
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
