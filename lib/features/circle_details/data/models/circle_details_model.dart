import '../../domain/entities/circle_details_entity.dart';
import '../../../circle_join/data/models/circle_category_model.dart';

class CircleDetailsModel extends CircleDetailsEntity {
  const CircleDetailsModel({
    required super.id,
    required super.name,
    required super.tagline,
    required super.bannerColor,
    required super.icon,
    required super.memberCount,
    required super.activityFrequency,
    required super.description,
    super.isJoined = false,
    super.type = '',
    super.country = '',
    super.industryTag = '',
    super.launchDate = '',
    super.meetingDate = '',
    super.meetingRepeat = '',
    super.cityState = '',
    super.founderName = '',
    super.founderCity = '',
    super.founderCompany = '',
    super.founderId = '',
    super.directorName = '',
    super.directorId = '',
    super.directorCity = '',
    super.directorCompany = '',
    super.industryDirectorName = '',
    super.industryDirectorCity = '',
    super.industryDirectorCompany = '',
    super.industryDirectorId = '',
    super.dedName = '',
    super.dedCity = '',
    super.dedCompany = '',
    super.dedId = '',
    super.stage = '',
    super.ranking = '',
    super.rankingTitle = '',
    super.members = const [],
    super.categories = const [],
  });

  factory CircleDetailsModel.fromJson(Map<String, dynamic> json) {
    final cityObj = json['city'];
    final List<dynamic> industryTags = json['industry_tags'] is List
        ? json['industry_tags']
        : [];
    final founderJson = json['founder'];
    final directorJson = json['director'];
    final industryDirectorJson = json['industry_director'];
    final dedJson = json['ded'];
    final rankingJson = json['circle_ranking'];
    final categoriesJson = json['categories'] as List<dynamic>?;

    String? findCity(dynamic data) {
      if (data == null) return null;
      if (data is Map) {
        final val =
            data['name'] ??
            data['cityName'] ??
            data['city_name'] ??
            data['city'];
        if (val is Map) return findCity(val);
        if (val != null &&
            val.toString().isNotEmpty &&
            val.toString().toLowerCase() != 'null') {
          return val.toString();
        }
      }
      if (data is String && data.isNotEmpty && data.toLowerCase() != 'null') {
        return data;
      }
      return null;
    }

    final founderCity =
        findCity(founderJson is Map ? founderJson['city'] : null) ??
        (json['founder_city'] ?? '').toString();
    final directorCity =
        findCity(directorJson is Map ? directorJson['city'] : null) ??
        (json['director_city'] ?? '').toString();
    final industryDirectorCity =
        findCity(
          industryDirectorJson is Map ? industryDirectorJson['city'] : null,
        ) ??
        (json['industry_director_city'] ?? '').toString();
    final dedCity =
        findCity(dedJson is Map ? dedJson['city'] : null) ??
        (json['ded_city'] ?? '').toString();

    return CircleDetailsModel(
      id: (json['id'] ?? json['circle_id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? 'Circle').toString(),
      tagline: (json['tagline'] ?? json['subtitle'] ?? '').toString(),
      bannerColor: (json['banner_color'] ?? json['color'] ?? 'purple')
          .toString(),
      icon: (json['icon'] ?? 'project').toString(),
      memberCount:
          _parseInt(json['member_count']) ??
          _parseInt(json['members_count']) ??
          _parseInt(json['members']) ??
          0,
      activityFrequency:
          (json['meeting_frequency'] ?? json['activity_frequency'] ?? '')
              .toString(),
      description: (json['description'] ?? json['details'] ?? '').toString(),
      isJoined: json['is_member'] == true ||
          json['is_member']?.toString() == 'true' ||
          json['is_member']?.toString() == '1' ||
          json['is_joined'] == true ||
          json['is_joined']?.toString() == 'true' ||
          json['is_joined']?.toString() == '1' ||
          json['isJoined'] == true ||
          json['isJoined']?.toString() == 'true' ||
          json['isJoined']?.toString() == '1' ||
          (json['member_status']?.toString().toLowerCase() == 'approved'),
      type: (json['type'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      industryTag: industryTags.isNotEmpty
          ? industryTags.join(', ')
          : (json['industry_tag'] ?? json['industry'] ?? '').toString(),
      launchDate: (json['launch_date'] ?? '').toString(),
      meetingDate: (json['meeting_date'] ?? '').toString(),
      meetingRepeat: (json['meeting_repeat'] ?? '').toString(),
      cityState: cityObj is Map<String, dynamic>
          ? [cityObj['name'], cityObj['state']]
                .where(
                  (s) =>
                      s != null &&
                      s.toString().isNotEmpty &&
                      s.toString().toLowerCase() != 'null',
                )
                .join(', ')
          : (findCity(cityObj) ?? json['city_state'] ?? json['location'] ?? '')
                .toString(),
      founderName: founderJson is Map<String, dynamic>
          ? (founderJson['display_name'] ?? founderJson['name'] ?? '')
          : (json['founder_name'] ?? '').toString(),
      founderId: founderJson is Map<String, dynamic>
          ? (founderJson['id'] ?? json['founder_user_id'] ?? json['circle_founder_user_id'] ?? '').toString()
          : (json['founder_user_id'] ?? json['circle_founder_user_id'] ?? '').toString(),
      founderCity: founderCity,
      founderCompany: founderJson is Map<String, dynamic>
          ? (founderJson['company_name'] ?? '')
          : (json['founder_company'] ?? '').toString(),
      directorName: directorJson is Map<String, dynamic>
          ? (directorJson['name'] ?? directorJson['display_name'] ?? '')
          : (json['director_name'] ?? '').toString(),
      directorId: directorJson is Map<String, dynamic>
          ? (directorJson['id'] ?? json['director_user_id'] ?? json['circle_director_user_id'] ?? '').toString()
          : (json['director_user_id'] ?? json['circle_director_user_id'] ?? '').toString(),
      directorCity: directorCity,
      directorCompany: directorJson is Map<String, dynamic>
          ? (directorJson['company_name'] ?? '')
          : (json['director_company'] ?? '').toString(),
      industryDirectorName: industryDirectorJson is Map<String, dynamic>
          ? (industryDirectorJson['name'] ??
                industryDirectorJson['display_name'] ??
                '')
          : (json['industry_director_name'] ?? '').toString(),
      industryDirectorId: industryDirectorJson is Map<String, dynamic>
          ? (industryDirectorJson['id'] ?? json['industry_director_user_id'] ?? '').toString()
          : (json['industry_director_user_id'] ?? '').toString(),
      industryDirectorCity: industryDirectorCity,
      industryDirectorCompany: industryDirectorJson is Map<String, dynamic>
          ? (industryDirectorJson['company_name'] ?? '')
          : (json['industry_director_company'] ?? '').toString(),
      dedName: dedJson is Map<String, dynamic>
          ? (dedJson['name'] ?? dedJson['display_name'] ?? '')
          : (json['ded_name'] ?? '').toString(),
      dedId: dedJson is Map<String, dynamic>
          ? (dedJson['id'] ?? json['ded_user_id'] ?? '').toString()
          : (json['ded_user_id'] ?? '').toString(),
      dedCity: dedCity,
      dedCompany: dedJson is Map<String, dynamic>
          ? (dedJson['company_name'] ?? '')
          : (json['ded_company'] ?? '').toString(),
      stage: (json['circle_stage'] ?? json['stage'] ?? '').toString(),
      ranking: rankingJson is Map<String, dynamic>
          ? (rankingJson['rank'] ?? '').toString()
          : (json['ranking'] ?? '').toString(),
      rankingTitle: rankingJson is Map<String, dynamic>
          ? (rankingJson['title'] ?? '').toString()
          : '',
      categories:
          categoriesJson
              ?.map(
                (e) => CircleCategoryModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class CircleMemberModel extends CircleMemberEntity {
  const CircleMemberModel({
    required super.id,
    required super.name,
    required super.username,
    required super.avatar,
    super.city,
    super.role,
    super.bio,
    super.designation,
    super.companyName,
    super.category,
    super.lifeImpactedCount,
  });

  factory CircleMemberModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] ?? json;
    final String id = (user['id'] ?? json['id'] ?? '').toString();
    final String name = (user['name'] ?? user['display_name'] ?? '').toString();
    final String designation = (user['designation'] ?? '').toString().trim();
    final String company = (user['company_name'] ?? '').toString().trim();

    String? categoryName;
    final categories = user['categories'] ?? json['categories'];
    if (categories is List && categories.isNotEmpty) {
      final List<String> paths = [];
      for (var cat in categories) {
        if (cat is Map) {
          final List<String> segments = [];
          final l1 = cat['level1_category'];
          if (l1 is Map && l1['name'] != null) {
            segments.add(l1['name'].toString());
          }
          final l2 = cat['level2_category'];
          if (l2 is Map && l2['name'] != null) {
            segments.add(l2['name'].toString());
          }
          final l3 = cat['level3_category'];
          if (l3 is Map && l3['name'] != null) {
            segments.add(l3['name'].toString());
          }
          final l4 = cat['level4_category'];
          if (l4 is Map && l4['name'] != null) {
            segments.add(l4['name'].toString());
          }
          if (segments.isNotEmpty) paths.add(segments.join(' > '));
        }
      }
      if (paths.isNotEmpty) categoryName = paths.join('\n');
    }

    String? cityName;
    final profile = user['profile'] is Map ? user['profile'] : null;

    // Recursive helper to find a city name string in various data structures
    String? findCity(dynamic data) {
      if (data == null) return null;
      if (data is Map) {
        final val =
            data['name'] ??
            data['cityName'] ??
            data['city_name'] ??
            data['display_name'] ??
            data['title'] ??
            data['city'] ??
            data['location'];

        if (val is Map) return findCity(val);
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString().toLowerCase() != 'null' &&
            val.toString() != '0') {
          return val.toString().trim();
        }
      } else if (data is String &&
          data.trim().isNotEmpty &&
          data.toLowerCase() != 'null' &&
          data != '0') {
        return data.trim();
      }
      return null;
    }

    cityName =
        findCity(json['city']) ??
        findCity(user['city']) ??
        findCity(profile != null ? profile['city'] : null) ??
        findCity(json['location']) ??
        findCity(user['location']) ??
        findCity(profile != null ? profile['location'] : null) ??
        findCity(json['city_name']) ??
        findCity(user['city_name']);

    String? countryName =
        findCity(json['country']) ??
        findCity(user['country']) ??
        findCity(profile != null ? profile['country'] : null);

    if (cityName != null && cityName.isNotEmpty) {
      cityName = cityName
          .split(' ')
          .map((word) {
            if (word.isEmpty) return word;
            return word[0].toUpperCase() + word.substring(1).toLowerCase();
          })
          .join(' ');
    }

    if (countryName != null && countryName.isNotEmpty) {
      countryName = countryName
          .split(' ')
          .map((word) {
            if (word.isEmpty) return word;
            return word[0].toUpperCase() + word.substring(1).toLowerCase();
          })
          .join(' ');

      if (cityName != null && cityName.isNotEmpty) {
        cityName = '$cityName, $countryName';
      } else {
        cityName = countryName;
      }
    }

    int? lifeImpactedCount;
    final rawLifeImpacted =
        user['life_impacted_count'] ??
        user['lifeImpactedCount'] ??
        json['life_impacted_count'] ??
        json['lifeImpactedCount'];
    if (rawLifeImpacted != null) {
      if (rawLifeImpacted is num) {
        lifeImpactedCount = rawLifeImpacted.toInt();
      } else {
        lifeImpactedCount = int.tryParse(rawLifeImpacted.toString());
      }
    }

    return CircleMemberModel(
      id: id,
      name: name,
      username: (user['username'] ?? user['email'] ?? '').toString(),
      avatar: (user['profile_photo_url'] ?? user['avatar'] ?? '').toString(),
      city: cityName,
      role: (json['role'] ?? user['role'] ?? '').toString(),
      bio: (user['membership_status'] ?? '').toString(),
      designation: designation,
      companyName: company,
      category: categoryName,
      lifeImpactedCount: lifeImpactedCount,
    );
  }
}
