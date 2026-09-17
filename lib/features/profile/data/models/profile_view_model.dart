import 'package:unity/features/profile/domain/entities/profile_view_entity.dart';
import 'package:unity/utils/media_url_utils.dart';

class ProfileViewerModel extends ProfileViewerEntity {
  ProfileViewerModel({
    required super.id,
    required super.name,
    super.profileImageUrl,
    super.companyName,
    super.designation,
    super.category,
    super.city,
    super.country,
    super.timezone,
    super.industry,
    super.lifeImpactedCount = 0,
    super.isVerified = false,
    super.rawJson = const <String, dynamic>{},
  });

  factory ProfileViewerModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> safeMap = {};
    try {
      safeMap = Map<String, dynamic>.from(json);
    } catch (_) {}

    final String parsedId =
        json['id']?.toString() ??
        json['viewer_id']?.toString() ??
        json['user_id']?.toString() ??
        '';

    String name =
        json['name']?.toString() ??
        json['display_name']?.toString() ??
        json['full_name']?.toString() ??
        '';
    if (name.trim().isEmpty) {
      final fname = json['first_name']?.toString() ?? '';
      final lname = json['last_name']?.toString() ?? '';
      name = '$fname $lname'.trim();
    }

    final rawUrl =
        json['profile_image_url']?.toString() ??
        json['profile_photo_url']?.toString() ??
        json['profile_photo']?.toString() ??
        json['avatar']?.toString() ??
        json['avatar_url']?.toString() ??
        json['image_url']?.toString() ??
        json['image']?.toString();

    int parsedImpact = 0;
    final rawImpact =
        json['life_impacted_count'] ??
        json['total_life_impact'] ??
        json['lifeImpactedCount'] ??
        json['impact_score'] ??
        json['lives_impacted'] ??
        json['lives_impacted_count'] ??
        json['impact_coin'] ??
        json['impact_coins'] ??
        json['coins_balance'] ??
        json['coins'] ??
        json['life_impact'] ??
        json['life_impact_count'] ??
        json['impact_count'];
    if (rawImpact != null) {
      parsedImpact = int.tryParse(rawImpact.toString()) ?? 0;
    }

    String? cityName;
    if (json['city'] != null) {
      if (json['city'] is Map) {
        cityName =
            json['city']['name']?.toString() ??
            json['city']['city_name']?.toString();
      } else {
        cityName = json['city']?.toString();
      }
    }
    cityName ??=
        json['city_name']?.toString() ??
        json['address']?.toString() ??
        json['location']?.toString();

    final String? company =
        json['company_name']?.toString() ??
        json['company']?.toString() ??
        json['business_name']?.toString() ??
        json['business']?.toString();

    final String? designation =
        json['designation']?.toString() ??
        json['position']?.toString() ??
        json['role']?.toString();

    final String? category =
        json['level4_category']?.toString() ??
        json['level_4_category']?.toString() ??
        json['level4Category']?.toString() ??
        json['other_category_name']?.toString() ??
        json['custom_category_name']?.toString() ??
        json['business_sub_category']?.toString() ??
        json['category']?.toString() ??
        json['business_category']?.toString() ??
        json['business_type']?.toString() ??
        json['industry']?.toString();

    final String? country =
        json['country']?.toString() ??
        json['country_name']?.toString() ??
        (json['city'] is Map ? json['city']['country']?.toString() : null);

    final bool verified =
        json['is_verified'] == true ||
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
      country: country,
      timezone: json['timezone']?.toString(),
      industry: json['industry']?.toString(),
      lifeImpactedCount: parsedImpact,
      isVerified: verified,
      rawJson: safeMap,
    );
  }
}

class ProfileViewItemModel extends ProfileViewItemEntity {
  ProfileViewItemModel({
    required super.id,
    super.viewedAt,
    required super.viewer,
  });

  factory ProfileViewItemModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final rawDate =
        json['viewed_at']?.toString() ?? json['created_at']?.toString();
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

class ProfileViewsResponseModel extends ProfileViewsResponseEntity {
  ProfileViewsResponseModel({
    required super.totalViews,
    required super.views,
    super.currentPage = 1,
    super.lastPage = 1,
    super.perPage = 15,
    super.total = 0,
  });

  factory ProfileViewsResponseModel.fromJson(Map<String, dynamic> json) {
    int total = 0;
    if (json['total_views'] != null) {
      total = int.tryParse(json['total_views'].toString()) ?? 0;
    } else if (json['total'] != null) {
      total = int.tryParse(json['total'].toString()) ?? 0;
    }

    Map<String, dynamic>? paginationMap;
    if (json['pagination'] is Map) {
      paginationMap = Map<String, dynamic>.from(json['pagination'] as Map);
    }

    final int currentPage = int.tryParse(
          paginationMap?['current_page']?.toString() ??
              json['current_page']?.toString() ??
              '1',
        ) ??
        1;

    final int lastPage = int.tryParse(
          paginationMap?['last_page']?.toString() ??
              json['last_page']?.toString() ??
              '1',
        ) ??
        1;

    final int perPage = int.tryParse(
          paginationMap?['per_page']?.toString() ??
              json['per_page']?.toString() ??
              '15',
        ) ??
        15;

    final int paginationTotal = int.tryParse(
          paginationMap?['total']?.toString() ??
              json['total']?.toString() ??
              '$total',
        ) ??
        total;

    List<ProfileViewItemModel> items = [];
    dynamic rawViews = json['views'] ?? json['data'] ?? json['items'];
    if (rawViews is List) {
      items = rawViews
          .whereType<Map<String, dynamic>>()
          .map((item) => ProfileViewItemModel.fromJson(item))
          .toList();
    }

    return ProfileViewsResponseModel(
      totalViews: total > 0 ? total : paginationTotal,
      views: items,
      currentPage: currentPage,
      lastPage: lastPage,
      perPage: perPage,
      total: paginationTotal,
    );
  }
}
