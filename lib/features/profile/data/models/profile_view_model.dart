import 'package:unity/utils/media_url_utils.dart';

class ProfileViewerModel {
  final String id;
  final String name;
  final String? profileImageUrl;
  final String? companyName;
  final String? designation;
  final String? category;
  final String? city;
  final String? timezone;
  final String? industry;
  final int lifeImpactedCount;
  final bool isVerified;
  final Map<String, dynamic> rawJson;

  ProfileViewerModel({
    required this.id,
    required this.name,
    this.profileImageUrl,
    this.companyName,
    this.designation,
    this.category,
    this.city,
    this.timezone,
    this.industry,
    this.lifeImpactedCount = 0,
    this.isVerified = false,
    this.rawJson = const <String, dynamic>{},
  });

  factory ProfileViewerModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> safeMap = {};
    try {
      safeMap = Map<String, dynamic>.from(json);
    } catch (_) {}

    final String parsedId = json['id']?.toString() ??
        json['viewer_id']?.toString() ??
        json['user_id']?.toString() ??
        '';

    String name = json['name']?.toString() ??
        json['display_name']?.toString() ??
        json['full_name']?.toString() ??
        '';
    if (name.trim().isEmpty) {
      final fname = json['first_name']?.toString() ?? '';
      final lname = json['last_name']?.toString() ?? '';
      name = '$fname $lname'.trim();
    }

    final rawUrl = json['profile_image_url']?.toString() ??
        json['profile_photo_url']?.toString() ??
        json['profile_photo']?.toString() ??
        json['avatar']?.toString() ??
        json['avatar_url']?.toString() ??
        json['image_url']?.toString() ??
        json['image']?.toString();

    int parsedImpact = 0;
    final rawImpact = json['life_impacted_count'] ??
        json['total_life_impact'] ??
        json['impact_count'] ??
        json['lives_impacted'] ??
        json['lives_impacted_count'];
    if (rawImpact != null) {
      parsedImpact = int.tryParse(rawImpact.toString()) ?? 0;
    }

    String? cityName;
    if (json['city'] != null) {
      if (json['city'] is Map) {
        cityName = json['city']['name']?.toString() ?? json['city']['city_name']?.toString();
      } else {
        cityName = json['city']?.toString();
      }
    }
    cityName ??= json['city_name']?.toString() ??
        json['address']?.toString() ??
        json['location']?.toString();

    final String? company = json['company_name']?.toString() ??
        json['company']?.toString() ??
        json['business_name']?.toString() ??
        json['business']?.toString();

    final String? designation = json['designation']?.toString() ??
        json['position']?.toString() ??
        json['role']?.toString();

    final String? category = json['category']?.toString() ??
        json['business_category']?.toString() ??
        json['business_type']?.toString() ??
        json['industry']?.toString();

    final bool verified = json['is_verified'] == true ||
        json['is_verified_peer'] == true ||
        json['isVerified'] == true;

    return ProfileViewerModel(
      id: parsedId,
      name: name,
      profileImageUrl: rawUrl != null && rawUrl.isNotEmpty
          ? MediaUrlUtils.resolveMediaUrl(rawUrl)
          : null,
      companyName: company,
      designation: designation,
      category: category,
      city: cityName,
      timezone: json['timezone']?.toString(),
      industry: json['industry']?.toString(),
      lifeImpactedCount: parsedImpact,
      isVerified: verified,
      rawJson: safeMap,
    );
  }
}

class ProfileViewItemModel {
  final String id;
  final DateTime? viewedAt;
  final ProfileViewerModel viewer;

  ProfileViewItemModel({
    required this.id,
    this.viewedAt,
    required this.viewer,
  });

  factory ProfileViewItemModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final rawDate = json['viewed_at']?.toString() ?? json['created_at']?.toString();
    if (rawDate != null && rawDate.isNotEmpty) {
      try {
        parsedDate = DateTime.parse(rawDate);
      } catch (_) {}
    }

    Map<String, dynamic> viewerMap = {};
    if (json['viewer'] is Map) {
      try {
        viewerMap = Map<String, dynamic>.from(json['viewer'] as Map);
      } catch (_) {}
    } else if (json['user'] is Map) {
      try {
        viewerMap = Map<String, dynamic>.from(json['user'] as Map);
      } catch (_) {}
    } else if (json['member'] is Map) {
      try {
        viewerMap = Map<String, dynamic>.from(json['member'] as Map);
      } catch (_) {}
    } else {
      viewerMap = json;
    }

    return ProfileViewItemModel(
      id: json['id']?.toString() ?? viewerMap['id']?.toString() ?? '',
      viewedAt: parsedDate,
      viewer: ProfileViewerModel.fromJson(viewerMap),
    );
  }
}

class ProfileViewsResponseModel {
  final int totalViews;
  final List<ProfileViewItemModel> views;

  ProfileViewsResponseModel({
    required this.totalViews,
    required this.views,
  });

  factory ProfileViewsResponseModel.fromJson(Map<String, dynamic> json) {
    int total = 0;
    if (json['total_views'] != null) {
      total = int.tryParse(json['total_views'].toString()) ?? 0;
    } else if (json['total'] != null) {
      total = int.tryParse(json['total'].toString()) ?? 0;
    }

    List<ProfileViewItemModel> items = [];
    dynamic rawViews = json['views'] ?? json['data'] ?? json['items'];
    if (rawViews is List) {
      items = rawViews
          .whereType<Map<String, dynamic>>()
          .map((item) => ProfileViewItemModel.fromJson(item))
          .toList();
    }

    return ProfileViewsResponseModel(
      totalViews: total,
      views: items,
    );
  }
}
