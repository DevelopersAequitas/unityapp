import 'package:flutter/foundation.dart';
import '../../../../core/utils/media_url_utils.dart';
import '../../domain/entities/timeline_author_entity.dart';

class TimelineAuthorModel {
  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? profilePhotoUrl;
  final bool isVerified;
  final String? designation;
  final String? companyName;
  final String? level4Category;
  final String? city;
  final bool isPro;
  final int? lifeImpactedCount;

  const TimelineAuthorModel({
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.profilePhotoUrl,
    this.isVerified = false,
    this.designation,
    this.companyName,
    this.level4Category,
    this.city,
    this.isPro = false,
    this.lifeImpactedCount,
  });

  static String? _extractString(dynamic val) {
    if (val == null) return null;
    if (val is Map) {
      final cand =
          val['name'] ?? val['category_name'] ?? val['title'] ?? val['label'];
      if (cand != null) {
        final s = cand.toString().trim();
        return (s.isEmpty || s.toLowerCase() == 'null') ? null : s;
      }
    }
    final s = val.toString().trim();
    return (s.isEmpty || s.toLowerCase() == 'null') ? null : s;
  }

  static String? _firstNestedCity(List<dynamic> maps) {
    for (final m in maps) {
      if (m is! Map) continue;
      final c = _extractString(m['city']) ?? _extractString(m['city_name']);
      if (c != null) return c;
    }
    return null;
  }

  factory TimelineAuthorModel.fromJson(Map<String, dynamic> json) {
    final first = (json['first_name'] ?? json['firstname']) as String?;
    final last = (json['last_name'] ?? json['lastname']) as String?;
    final rawDisplay =
        (json['display_name'] ??
                json['name'] ??
                json['full_name'] ??
                json['username'] ??
                json['user_name'] ??
                json['contact_name'])
            ?.toString();
    final computedName = (rawDisplay != null && rawDisplay.trim().isNotEmpty)
        ? rawDisplay.trim()
        : ('${first ?? ''} ${last ?? ''}'.trim().isNotEmpty
              ? '${first ?? ''} ${last ?? ''}'.trim()
              : 'Peers Member');

    final rawPhoto =
        (json['profile_photo_url'] ??
                json['profile_photo_image'] ??
                json['profile_image'] ??
                json['avatar_url'] ??
                json['avatar'] ??
                json['photo_url'] ??
                json['user_avatar'] ??
                json['profile_photo'] ??
                json['photo'])
            ?.toString();
    final photoUrl = (rawPhoto != null && rawPhoto.trim().isNotEmpty)
        ? MediaUrlUtils.resolve(rawPhoto.trim())
        : null;

    final resolvedCat =
        _extractString(json['level4_category']) ??
        _extractString(json['category']) ??
        _extractString(json['category_name']) ??
        _extractString(json['business_sub_category']) ??
        _extractString(json['business_category']) ??
        _extractString(json['main_business_category']) ??
        _extractString(json['level3_category']) ??
        _extractString(json['level2_category']) ??
        _extractString(json['level1_category']) ??
        _extractString(json['sector']) ??
        _extractString(json['industry']) ??
        (json['categories'] is List && (json['categories'] as List).isNotEmpty
            ? _extractString((json['categories'] as List).first)
            : null);

    // The feed sends `city` and `city_name`. The rest are older or nested
    // shapes, kept so a city is never dropped when it is present somewhere.
    final nested = [json['profile'], json['address'], json['business']];
    final resolvedCity =
        _extractString(json['city']) ??
        _extractString(json['city_name']) ??
        _extractString(json['current_city']) ??
        _extractString(json['business_city']) ??
        _extractString(json['location']) ??
        _firstNestedCity(nested);
    if (kDebugMode && resolvedCity == null) {
      // Shows in the console when a post arrives with no city at all, which
      // means the server did not send it.
      debugPrint(
        '[TimelineAuthor] no city for "${json['display_name'] ?? json['id']}". '
        'Keys: ${json.keys.toList()}',
      );
    }

    final bool isPro =
        json['is_pro'] == true ||
        json['is_pro'] == 1 ||
        json['is_pro'] == '1' ||
        json['is_pro'] == 'true' ||
        json['isPro'] == true;

    final rawImpact = json['life_impacted_count'] ?? json['total_life_impact'];
    final int? impact = rawImpact is num
        ? rawImpact.toInt()
        : int.tryParse(rawImpact?.toString() ?? '');

    return TimelineAuthorModel(
      id: (json['id'] ?? json['user_id'] ?? json['member_id'] ?? '').toString(),
      displayName: computedName,
      firstName: first,
      lastName: last,
      profilePhotoUrl: photoUrl,
      isVerified: json['is_verified'] as bool? ?? false,
      designation:
          (json['designation'] ??
                  json['headline'] ??
                  json['role'] ??
                  json['profession'])
              ?.toString(),
      companyName:
          (json['company_name'] ?? json['company'] ?? json['business_name'])
              ?.toString(),
      level4Category: resolvedCat,
      city: resolvedCity,
      isPro: isPro,
      lifeImpactedCount: impact,
    );
  }

  TimelineAuthorEntity toEntity() {
    return TimelineAuthorEntity(
      id: id,
      displayName: displayName,
      firstName: firstName,
      lastName: lastName,
      profilePhotoUrl: profilePhotoUrl,
      isVerified: isVerified,
      designation: designation,
      companyName: companyName,
      level4Category: level4Category,
      city: city,
      isPro: isPro,
      lifeImpactedCount: lifeImpactedCount,
    );
  }
}
