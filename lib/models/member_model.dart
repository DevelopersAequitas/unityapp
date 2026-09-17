import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/utils/string_utils.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/utils/media_url_utils.dart';

class CityModel {
  final String? id;
  final String name;

  CityModel({this.id, required this.name});

  factory CityModel.fromJson(Map<String, dynamic> json) {
    String name = json['name']?.toString() ?? '';

    // Handle cases where the name itself is a JSON-like string: "{id: null, name: Ahmedabad}"
    if (name.contains('name:')) {
      final match = RegExp(r'name:\s*([^,}]+)').firstMatch(name);
      if (match != null) {
        name = match.group(1)?.trim() ?? name;
      }
    }

    return CityModel(id: json['id']?.toString(), name: name);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}

class MemberListItem {
  final String id;
  final String displayName;
  final String? companyName;
  final String? city;
  final String? profilePhotoUrl;
  final String? medalRank;
  final ProfileMatchModel? profileMatch;
  final String? designation;
  final String? category;
  final int? lifeImpactedCount;
  final bool isBookmark;
  final bool isVerified;

  MemberListItem({
    required this.id,
    required this.displayName,
    this.companyName,
    this.city,
    this.profilePhotoUrl,
    this.medalRank,
    this.profileMatch,
    this.designation,
    this.category,
    this.lifeImpactedCount,
    this.isBookmark = false,
    this.isVerified = false,
  });

  factory MemberListItem.fromJson(Map<String, dynamic> json) {
    String? cityName;
    if (json['city'] != null) {
      if (json['city'] is Map) {
        cityName = json['city']['name']?.toString();
      } else {
        cityName = json['city']?.toString();
      }
    }

    String? countryName;
    if (json['country'] != null) {
      if (json['country'] is Map) {
        countryName = json['country']['name']?.toString();
      } else {
        countryName = json['country']?.toString();
      }
    }

    // Handle display_name / name with fallback to first_name + last_name
    String displayName =
        json['name']?.toString() ?? json['display_name']?.toString() ?? '';
    if (displayName.isEmpty) {
      final firstName = json['first_name']?.toString() ?? '';
      final lastName = json['last_name']?.toString() ?? '';
      displayName = '$firstName $lastName'.trim();
    }

    // If still empty, use a default
    if (displayName.isEmpty) {
      displayName = 'Unknown User';
    }

    // Ensure consistent capitalization for display name, company and city
    displayName = StringUtils.capitalizeEachWord(displayName);
    final companyName = StringUtils.capitalizeEachWord(
      json['company_name']?.toString() ??
          json['company']?.toString() ??
          json['business_name']?.toString(),
    );

    String formattedCityName = cityName?.trim() ?? '';
    String formattedCountryName = countryName?.trim() ?? '';

    if (formattedCountryName.isNotEmpty &&
        !formattedCityName.toLowerCase().contains(formattedCountryName.toLowerCase())) {
      if (formattedCityName.isNotEmpty) {
        formattedCityName = '$formattedCityName, $formattedCountryName';
      } else {
        formattedCityName = formattedCountryName;
      }
    }

    // Handle profile photo URL - check multiple possible field names
    String? profilePhotoUrl =
        json['profile_photo_image']?.toString() ??
        json['profile_photo_url']?.toString() ??
        json['profile_photo']?.toString() ??
        json['avatar']?.toString() ??
        json['avatar_url']?.toString() ??
        json['photo_url']?.toString();

    int? lifeImpactedCount;
    final dynamic rawImpactValue =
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
        json['impact_count'] ??
        (json['user'] is Map ? (json['user'] as Map)['life_impacted_count'] ?? (json['user'] as Map)['total_life_impact'] ?? (json['user'] as Map)['impact_score'] : null);
    if (rawImpactValue != null) {
      if (rawImpactValue is num) {
        lifeImpactedCount = rawImpactValue.toInt();
      } else {
        lifeImpactedCount = int.tryParse(rawImpactValue.toString());
      }
    }

    final isVerified = json['is_verified'] == true || json['is_verified_peer'] == true;

    return MemberListItem(
      id: json['id']?.toString() ?? '',
      displayName: displayName,
      companyName: companyName,
      city: formattedCityName.isNotEmpty ? formattedCityName : null,
      profilePhotoUrl: (profilePhotoUrl != null && profilePhotoUrl != 'null' && profilePhotoUrl.isNotEmpty) ? profilePhotoUrl : null,
      medalRank:
          json['medal_rank']?.toString() ??
          json['rank']?.toString() ??
          json['medalRank']?.toString(),
      profileMatch: json['profile_match'] != null
          ? ProfileMatchModel.fromJson(
              json['profile_match'],
            )
          : null,
      designation:
          json['designation']?.toString() ??
          json['position']?.toString() ??
          json['professional_summary']?.toString(),
      category: (() {
        final rawCat = json['level4_category'] ??
            json['level_4_category'] ??
            json['level4Category'] ??
            json['level4'] ??
            json['business_sub_category'] ??
            json['category'] ??
            json['business_type'] ??
            json['industry'];
        if (rawCat == null) return null;
        if (rawCat is Map) {
          return rawCat['name']?.toString() ?? rawCat['category_name']?.toString();
        }
        final str = rawCat.toString().trim();
        if (str.contains('>')) {
          final parts = str.split('>').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          return parts.length >= 4 ? parts[3] : parts.last;
        }
        return str.isNotEmpty && str != 'null' ? str : null;
      })(),
      lifeImpactedCount: lifeImpactedCount,
      isBookmark: json['is_bookmark'] == true || json['is_bookmarked'] == true,
      isVerified: isVerified,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': displayName,
      'display_name': displayName,
      'company_name': companyName,
      'city': city,
      'profile_photo_image': profilePhotoUrl,
      'profile_photo_url': profilePhotoUrl,
      'medal_rank': medalRank,
      'profile_match': profileMatch?.toJson(),
      'designation': designation,
      'level4_category': category,
      'category': category,
      'life_impacted_count': lifeImpactedCount,
      'is_bookmark': isBookmark,
      'is_verified': isVerified,
    };
  }
}

class MemberDetail {
  final String id;
  final String publicProfileSlug;
  final String firstName;
  final String lastName;
  final String displayName;
  final String? companyName;
  final String? designation;
  final String? email;
  final String? phone;
  final CityModel? city;
  final String? bio;
  final String membershipStatus;
  final DateTime? membershipStartsAt;
  final DateTime? membershipEndsAt;
  final DateTime? circleJoinedAt;
  final DateTime? circleExpiresAt;
  final int coinsBalance;
  final String? profilePhotoUrl;
  final String? coverPhotoUrl;
  final String? businessType;
  final SocialLinks? socialLinks;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? medalRank;
  final List<String> awards;
  final List<String> rewards;
  final List<String> goals;
  final List<String> achievements;
  final List<String> businessKeywords;
  final List<String> skills;
  final List<String> interests;
  final List<CircleJoinEntity> joinedCircles;
  final int connectionsCount;
  final int followersCount;
  final int followingCount;
  final int meetingsDoneCount;
  final int? experienceYears;
  final String? experienceSummary;
  final bool isFollowing;
  final String? connectionStatus;
  final ProfileMatchModel? profileMatch;
  final String? contactVisibility;
  final int creativesCount;
  final bool isBookmark;
  final String? introVideoId;
  final String? introVideoUrl;

  final int lifeImpactedCount;
  final String? state;
  final String? country;
  final String? preferredLanguage;
  final String? businessSubCategory;
  final String? companyType;
  final int? yearOfEstablishment;
  final String? annualRevenueRange;
  final String? numberOfEmployees;
  final String? gstNumber;
  final String? businessWebsite;
  final String? superpower;
  final List<String> iCanHelpWith;
  final List<String> iAmLookingFor;
  final String? productsServicesOffered;
  final String? secondaryMobile;
  final String? businessAddress;
  final String? businessCity;
  final String? businessState;
  final String? businessPincode;
  final String? businessCountry;
  final double? googleMapsLatitude;
  final double? googleMapsLongitude;
  final List<String> industriesOfInterest;
  final List<String> collaborationGoals;
  final String? preferredMeetingFormat;
  final bool willingToMentor;
  final bool openToCrossCityCollaboration;
  final bool openToSpeakingAtEvents;
  final List<ProfileMediaEntity> media;

  MemberDetail({
    required this.id,
    required this.publicProfileSlug,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    this.companyName,
    this.designation,
    this.email,
    this.phone,
    this.city,
    this.bio,
    required this.membershipStatus,
    this.membershipStartsAt,
    this.membershipEndsAt,
    this.circleJoinedAt,
    this.circleExpiresAt,
    required this.coinsBalance,
    this.profilePhotoUrl,
    this.coverPhotoUrl,
    this.businessType,
    this.socialLinks,
    this.lastLoginAt,
    required this.createdAt,
    required this.updatedAt,
    this.medalRank,
    this.awards = const [],
    this.rewards = const [],
    this.goals = const [],
    this.achievements = const [],
    this.businessKeywords = const [],
    this.skills = const [],
    this.interests = const [],
    this.joinedCircles = const [],
    this.connectionsCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.meetingsDoneCount = 0,
    this.experienceYears,
    this.experienceSummary,
    this.isFollowing = false,
    this.connectionStatus,
    this.isBookmark = false,
    this.state,
    this.country,
    this.preferredLanguage,
    this.businessSubCategory,
    this.companyType,
    this.yearOfEstablishment,
    this.annualRevenueRange,
    this.numberOfEmployees,
    this.gstNumber,
    this.businessWebsite,
    this.superpower,
    this.iCanHelpWith = const [],
    this.iAmLookingFor = const [],
    this.productsServicesOffered,
    this.secondaryMobile,
    this.businessAddress,
    this.businessCity,
    this.businessState,
    this.businessPincode,
    this.businessCountry,
    this.googleMapsLatitude,
    this.googleMapsLongitude,
    this.industriesOfInterest = const [],
    this.collaborationGoals = const [],
    this.preferredMeetingFormat,
    this.willingToMentor = false,
    this.openToCrossCityCollaboration = false,
    this.openToSpeakingAtEvents = false,
    this.media = const [],
    this.profileMatch,
    this.contactVisibility,
    this.creativesCount = 0,
    this.lifeImpactedCount = 0,
    this.introVideoId,
    this.introVideoUrl,
  });

  factory MemberDetail.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic raw) {
      if (raw == null) return const [];
      final List<String> result = [];

      if (raw is List) {
        for (final item in raw) {
          if (item != null) {
            // Split by comma in case items are grouped in a single string within the list
            final parts = item.toString().split(',');
            result.addAll(
              parts.map((e) => e.trim()).where((s) => s.isNotEmpty),
            );
          }
        }
      } else if (raw is String && raw.isNotEmpty) {
        final parts = raw.split(',');
        result.addAll(parts.map((e) => e.trim()).where((s) => s.isNotEmpty));
      }

      // Remove duplicates and maintain clean list
      return result.toSet().toList();
    }

    return MemberDetail(
      id: json['id']?.toString() ?? '',
      publicProfileSlug: json['public_profile_slug']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      companyName: json['company_name']?.toString(),
      designation: json['designation']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      city: json['city'] != null
          ? (json['city'] is Map
                ? CityModel.fromJson(json['city'] as Map<String, dynamic>)
                : null)
          : null,
      bio: json['bio']?.toString(),
      membershipStatus: json['membership_status']?.toString() ?? 'visitor',
      membershipStartsAt:
          membershipDateFromProfileMap(json, isEnd: false) ??
          parseApiDateTime(json['circle_joined_at']) ??
          parseApiDateTime(json['joined_at']),
      membershipEndsAt:
          membershipDateFromProfileMap(json, isEnd: true) ??
          parseApiDateTime(json['circle_expires_at']) ??
          parseApiDateTime(json['expires_at']),
      circleJoinedAt: parseApiDateTime(json['circle_joined_at']),
      circleExpiresAt: parseApiDateTime(json['circle_expires_at']),
      coinsBalance: json['coins_balance'] as int? ?? 0,
      profilePhotoUrl: (() {
        if (json['profile_photo'] is Map) {
          return json['profile_photo']['url']?.toString();
        }
        return json['profile_photo_url']?.toString() ??
            json['avatar_url']?.toString() ??
            json['avatar']?.toString();
      })(),
      coverPhotoUrl: (() {
        if (json['cover_photo'] is Map) {
          return json['cover_photo']['url']?.toString();
        }
        return json['cover_photo_url']?.toString() ??
            json['cover_url']?.toString();
      })(),
      businessType: json['business_type']?.toString(),
      socialLinks: json['social_links'] != null
          ? SocialLinks.fromJson(json['social_links'] as Map<String, dynamic>)
          : null,
      lastLoginAt: parseApiDateTime(json['last_login_at']),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'].toString())
          : DateTime.now(),
      medalRank:
          json['medal_rank']?.toString() ??
          json['rank']?.toString() ??
          json['medalRank']?.toString(),
      awards: parseList(json['awards'] ?? json['awards_won']),
      rewards: parseList(json['rewards'] ?? json['rewards_earned']),
      goals: parseList(json['goals'] ?? json['my_goals']),
      achievements: parseList(
        json['achievements'] ?? json['major_achievements'],
      ),
      businessKeywords: parseList(
        json['business_keywords'] ?? json['keywords'] ?? json['tags'],
      ),
      skills: parseList(json['skills']),
      interests: parseList(json['interests']),
      connectionsCount:
          json['connection_count'] as int? ??
          json['connections_count'] as int? ??
          json['connections'] as int? ??
          0,
      followersCount:
          json['followers_count'] as int? ??
          json['followers'] as int? ??
          json['follower_count'] as int? ??
          0,
      followingCount:
          json['following_count'] as int? ?? json['following'] as int? ?? 0,
      meetingsDoneCount:
          json['meetings_done_count'] as int? ??
          json['meeting_count'] as int? ??
          json['meetings_count'] as int? ??
          json['meetings_done'] as int? ??
          0,
      isFollowing: json['is_following'] as bool? ?? false,
      contactVisibility: json['contact_visibility']?.toString(),
      creativesCount:
          json['creatives_count'] as int? ??
          json['creative_count'] as int? ??
          json['posts_count'] as int? ??
          json['posts'] as int? ??
          0,
      lifeImpactedCount: (() {
        final keys = [
          'life_impacted_count',
          'total_life_impact',
          'lifeImpactedCount',
          'impact_score',
          'lives_impacted',
          'lives_impacted_count',
          'impact_coin',
          'impact_coins',
          'coins_balance',
          'coins',
          'life_impact',
          'life_impact_count',
          'impact_count',
        ];
        for (final key in keys) {
          final val = json[key];
          if (val != null) {
            if (val is num) return val.toInt();
            final parsed = int.tryParse(val.toString());
            if (parsed != null) return parsed;
          }
          if (json['user'] is Map && (json['user'] as Map)[key] != null) {
            final val = (json['user'] as Map)[key];
            if (val is num) return val.toInt();
            final parsed = int.tryParse(val.toString());
            if (parsed != null) return parsed;
          }
          if (json['data'] is Map && (json['data'] as Map)[key] != null) {
            final val = (json['data'] as Map)[key];
            if (val is num) return val.toInt();
            final parsed = int.tryParse(val.toString());
            if (parsed != null) return parsed;
          }
          if (json['profile'] is Map && (json['profile'] as Map)[key] != null) {
            final val = (json['profile'] as Map)[key];
            if (val is num) return val.toInt();
            final parsed = int.tryParse(val.toString());
            if (parsed != null) return parsed;
          }
        }
        return 0;
      })(),
      joinedCircles: (json['joined_circles'] is List)
          ? (json['joined_circles'] as List).map((c) {
              final cMap = c as Map<String, dynamic>;
              final inner = (cMap['circle'] is Map)
                  ? cMap['circle'] as Map<String, dynamic>
                  : cMap;
              return CircleJoinEntity(
                id: inner['id']?.toString() ?? '',
                name: inner['name']?.toString() ?? 'Circle',
                logoUrl:
                    (inner['logo_url'] ??
                            inner['logo'] ??
                            inner['image_url'] ??
                            inner['image'] ??
                            inner['icon'])
                        ?.toString(),
                joinedAt:
                    parseApiDateTime(cMap['joined_at'] ?? cMap['created_at']) ??
                    DateTime.now(),
                endsAt: parseApiDateTime(cMap['expires_at'] ?? cMap['ends_at']),
              );
            }).toList()
          : const [],
      experienceYears:
          json['experience_years'] as int? ??
          json['years_of_experience'] as int?,
      experienceSummary:
          json['experience_summary']?.toString() ??
          json['professional_summary']?.toString(),
      connectionStatus:
          json['connection_status']?.toString() ??
          json['connectionStatus']?.toString(),
      state: json['state'] is Map
          ? json['state']['name']?.toString()
          : json['state']?.toString(),
      country: json['country'] is Map
          ? json['country']['name']?.toString()
          : json['country']?.toString(),
      preferredLanguage: json['preferred_language']?.toString(),
      businessSubCategory: json['business_sub_category']?.toString(),
      companyType: json['company_type']?.toString(),
      yearOfEstablishment: json['year_of_establishment'] is int
          ? json['year_of_establishment']
          : int.tryParse(json['year_of_establishment']?.toString() ?? ''),
      annualRevenueRange: json['annual_revenue_range']?.toString(),
      numberOfEmployees: json['number_of_employees']?.toString(),
      gstNumber: json['gst_number']?.toString(),
      businessWebsite: json['business_website']?.toString(),
      superpower: json['superpower']?.toString(),
      iCanHelpWith: parseList(json['i_can_help_with']),
      iAmLookingFor: parseList(json['i_am_looking_for']),
      productsServicesOffered: json['products_services_offered']?.toString(),
      secondaryMobile: json['secondary_mobile']?.toString(),
      businessAddress: json['business_address']?.toString(),
      businessCity: json['business_city']?.toString(),
      businessState: json['business_state']?.toString(),
      businessPincode: json['business_pincode']?.toString(),
      businessCountry: json['business_country']?.toString(),
      googleMapsLatitude: json['google_maps_latitude'] is num
          ? (json['google_maps_latitude'] as num).toDouble()
          : double.tryParse(json['google_maps_latitude']?.toString() ?? ''),
      googleMapsLongitude: json['google_maps_longitude'] is num
          ? (json['google_maps_longitude'] as num).toDouble()
          : double.tryParse(json['google_maps_longitude']?.toString() ?? ''),
      industriesOfInterest: parseList(
        json['industries_of_interest'] ?? json['interested_industries'],
      ),
      collaborationGoals: parseList(
        json['collaboration_goals'] ?? json['collaboration_preferences'],
      ),
      preferredMeetingFormat: json['preferred_meeting_format']?.toString(),
      willingToMentor:
          json['willing_to_mentor'] == 1 || json['willing_to_mentor'] == true,
      openToCrossCityCollaboration:
          json['open_to_cross_city_collaboration'] == 1 ||
          json['open_to_cross_city_collaboration'] == true,
      openToSpeakingAtEvents:
          json['open_to_speaking_at_events'] == 1 ||
          json['open_to_speaking_at_events'] == true,
      media: (json['media'] is List)
          ? (json['media'] as List)
                .map((e) => e is Map ? ProfileMediaEntity.fromJson(Map<String, dynamic>.from(e)) : null)
                .whereType<ProfileMediaEntity>()
                .toList()
          : const [],
      profileMatch: json['profile_match'] != null
          ? ProfileMatchModel.fromJson(
              json['profile_match'] as Map<String, dynamic>,
            )
          : null,
      isBookmark: json['is_bookmark'] == true || json['is_bookmarked'] == true,
      introVideoId: (() {
        if (json['intro_video'] is Map) {
          return json['intro_video']['id']?.toString();
        }
        if (json['intro_video'] is String) {
          return json['intro_video'].toString();
        }
        return json['intro_video_id']?.toString() ??
            json['profile_video_id']?.toString();
      })(),
      introVideoUrl: (() {
        if (json['intro_video'] is Map) {
          final url = json['intro_video']['url']?.toString() ??
              json['intro_video']['path']?.toString();
          if (url != null && url.isNotEmpty) return url;
          final id = json['intro_video']['id']?.toString();
          if (id != null && id.isNotEmpty) {
            return MediaUrlUtils.resolveMediaUrl(id);
          }
        }
        if (json['intro_video'] is String) {
          return json['intro_video'].toString();
        }
        final directUrl = json['intro_video_url']?.toString() ??
            json['profile_video_url']?.toString();
        if (directUrl != null && directUrl.isNotEmpty) return directUrl;
        final directId = json['intro_video_id']?.toString() ??
            json['profile_video_id']?.toString();
        if (directId != null && directId.isNotEmpty) {
          return MediaUrlUtils.resolveMediaUrl(directId);
        }
        return null;
      })(),
    );
  }
}

class SocialLinks {
  final String? facebook;
  final String? instagram;
  final String? linkedin;
  final String? twitter;
  final String? youtube;
  final String? website;

  SocialLinks({
    this.facebook,
    this.instagram,
    this.linkedin,
    this.twitter,
    this.youtube,
    this.website,
  });

  factory SocialLinks.fromJson(Map<String, dynamic> json) {
    return SocialLinks(
      facebook: json['facebook']?.toString(),
      instagram: json['instagram']?.toString(),
      linkedin: json['linkedin']?.toString(),
      twitter: json['twitter']?.toString(),
      youtube: json['youtube']?.toString(),
      website: json['website']?.toString(),
    );
  }
}
