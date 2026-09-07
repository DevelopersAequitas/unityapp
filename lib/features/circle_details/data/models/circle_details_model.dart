import '../../domain/entities/circle_details_entity.dart';
import '../../../circle_join/data/models/circle_category_model.dart';
import '../../../../utils/media_url_utils.dart';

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
    super.dedId = '',
    super.dedCity = '',
    super.dedCompany = '',
    super.stage = '',
    super.ranking = '',
    super.rankingTitle = '',
    super.categories = const [],
    super.regionalLeadership = const [],
    super.circleLeadership = const [],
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

    final founderNameStr = founderJson is Map<String, dynamic>
        ? (founderJson['display_name'] ?? founderJson['name'] ?? '').toString()
        : (json['founder_name'] ?? '').toString();
    final founderIdStr = founderJson is Map<String, dynamic>
        ? (founderJson['id'] ??
                  json['founder_user_id'] ??
                  json['circle_founder_user_id'] ??
                  '')
              .toString()
        : (json['founder_user_id'] ?? json['circle_founder_user_id'] ?? '')
              .toString();
    final founderCompanyStr = founderJson is Map<String, dynamic>
        ? (founderJson['company_name'] ?? '').toString()
        : (json['founder_company'] ?? '').toString();

    final directorNameStr = directorJson is Map<String, dynamic>
        ? (directorJson['name'] ?? directorJson['display_name'] ?? '')
              .toString()
        : (json['director_name'] ?? '').toString();
    final directorIdStr = directorJson is Map<String, dynamic>
        ? (directorJson['id'] ??
                  json['director_user_id'] ??
                  json['circle_director_user_id'] ??
                  '')
              .toString()
        : (json['director_user_id'] ?? json['circle_director_user_id'] ?? '')
              .toString();
    final directorCompanyStr = directorJson is Map<String, dynamic>
        ? (directorJson['company_name'] ?? '').toString()
        : (json['director_company'] ?? '').toString();

    final industryDirectorNameStr = industryDirectorJson is Map<String, dynamic>
        ? (industryDirectorJson['name'] ??
                  industryDirectorJson['display_name'] ??
                  '')
              .toString()
        : (json['industry_director_name'] ?? '').toString();
    final industryDirectorIdStr = industryDirectorJson is Map<String, dynamic>
        ? (industryDirectorJson['id'] ??
                  json['industry_director_user_id'] ??
                  '')
              .toString()
        : (json['industry_director_user_id'] ?? '').toString();
    final industryDirectorCompanyStr =
        industryDirectorJson is Map<String, dynamic>
        ? (industryDirectorJson['company_name'] ?? '').toString()
        : (json['industry_director_company'] ?? '').toString();

    final dedNameStr = dedJson is Map<String, dynamic>
        ? (dedJson['name'] ?? dedJson['display_name'] ?? '').toString()
        : (json['ded_name'] ?? '').toString();
    final dedIdStr = dedJson is Map<String, dynamic>
        ? (dedJson['id'] ?? json['ded_user_id'] ?? '').toString()
        : (json['ded_user_id'] ?? '').toString();
    final dedCompanyStr = dedJson is Map<String, dynamic>
        ? (dedJson['company_name'] ?? '').toString()
        : (json['ded_company'] ?? '').toString();

    String extractAvatar(dynamic item) {
      if (item == null) return '';
      String raw = '';
      if (item is String) {
        raw = item.trim();
      } else if (item is Map<String, dynamic> || item is Map) {
        final direct =
            item['profile_photo_url'] ??
            item['profile_photo_image'] ??
            item['avatar_url'] ??
            item['avatar'] ??
            item['photo'] ??
            item['photo_url'] ??
            item['image'];
        if (direct is String &&
            direct.isNotEmpty &&
            direct.toLowerCase() != 'null') {
          raw = direct.trim();
        } else if (direct is Map) {
          final url = direct['url'] ?? direct['src'] ?? direct['path'];
          if (url != null &&
              url.toString().isNotEmpty &&
              url.toString().toLowerCase() != 'null') {
            raw = url.toString().trim();
          }
        } else {
          final profPhoto = item['profile_photo'];
          if (profPhoto is Map) {
            final url =
                profPhoto['url'] ?? profPhoto['src'] ?? profPhoto['path'];
            if (url != null &&
                url.toString().isNotEmpty &&
                url.toString().toLowerCase() != 'null') {
              raw = url.toString().trim();
            }
          } else if (profPhoto is String &&
              profPhoto.isNotEmpty &&
              profPhoto.toLowerCase() != 'null') {
            raw = profPhoto.trim();
          } else {
            final userObj = item['user'] ?? item['profile'];
            if (userObj is Map) {
              return extractAvatar(userObj);
            }
          }
        }
      }
      return MediaUrlUtils.resolveMediaUrl(raw);
    }

    String formatChairRole(String rawRole) {
      final trimmed = rawRole.trim();
      final lower = trimmed.toLowerCase();

      if (lower.contains('business growth') ||
          (lower.contains('growth') && (lower.contains('chair') || lower.contains('committee')))) {
        return 'Chair - Business Growth Committee';
      }

      if (lower.contains('membership') &&
          (lower.contains('chair') || lower.contains('committee') || lower.contains('lead') || lower.contains('head') || lower == 'membership')) {
        return 'Chair - Membership Committee';
      }

      if ((lower.contains('events') || lower.contains('event') || lower.contains('program')) &&
          (lower.contains('chair') || lower.contains('committee') || lower.contains('lead') || lower.contains('head') || lower.contains('events & programs'))) {
        return 'Chair - Events & Programs Committee';
      }

      return trimmed;
    }

    List<CircleLeaderEntity> parseLeaderData(dynamic rawData) {
      final List<CircleLeaderEntity> result = [];

      void addLeaderFromMap(Map<String, dynamic> item, [String? fallbackRole]) {
        String name = (item['name'] ?? item['display_name'] ?? '')
            .toString()
            .trim();
        if (name.isEmpty) {
          final fname = (item['first_name'] ?? '').toString().trim();
          final lname = (item['last_name'] ?? '').toString().trim();
          name = [fname, lname].where((s) => s.isNotEmpty).join(' ');
        }

        if (name.isNotEmpty && name.toLowerCase() != 'null') {
          final id = (item['id'] ?? item['user_id'] ?? '').toString();
          final rawRole =
              (item['role'] ??
                      item['designation'] ??
                      item['title'] ??
                      fallbackRole ??
                      'Leader')
                  .toString();
          final role = formatChairRole(rawRole);
          final company =
              (item['company'] ??
                      item['company_name'] ??
                      item['business_name'] ??
                      '')
                  .toString();
          final cty =
              findCity(item['city']) ??
              findCity(item['region']) ??
              (item['city_name'] ?? item['region'] ?? '').toString();
          final avatar = extractAvatar(item);

          result.add(
            CircleLeaderEntity(
              id: id,
              role: role,
              name: name,
              city: cty,
              company: company,
              avatar: avatar,
            ),
          );
        }
      }

      if (rawData is List) {
        for (var item in rawData) {
          if (item is Map<String, dynamic>) {
            addLeaderFromMap(item);
          }
        }
      } else if (rawData is Map<String, dynamic>) {
        rawData.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            final String humanizedRole = key
                .replaceAll('_', ' ')
                .split(' ')
                .map(
                  (w) =>
                      w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : '',
                )
                .join(' ');
            addLeaderFromMap(value, humanizedRole);
          } else if (value is List) {
            for (var subItem in value) {
              if (subItem is Map<String, dynamic>) {
                addLeaderFromMap(subItem);
              }
            }
          }
        });
      }

      return result;
    }

    dynamic regionalRaw =
        json['regional_leaders'] ??
        json['regional_leadership'] ??
        json['regional_team'] ??
        json['regional_board'];
    dynamic circleRaw =
        json['circle_leaders'] ??
        json['circle_leadership'] ??
        json['circle_team'] ??
        json['circle_board'];

    if (json['leadership'] is Map<String, dynamic>) {
      final leadershipMap = json['leadership'] as Map<String, dynamic>;
      regionalRaw ??=
          leadershipMap['regional'] ??
          leadershipMap['regional_leaders'] ??
          leadershipMap['regional_leadership'] ??
          leadershipMap['regional_team'];
      circleRaw ??=
          leadershipMap['circle'] ??
          leadershipMap['circle_leaders'] ??
          leadershipMap['circle_leadership'] ??
          leadershipMap['circle_team'];
    } else if (json['leadership'] is List) {
      circleRaw ??= json['leadership'];
    }

    final parsedRegional = parseLeaderData(regionalRaw);
    final parsedCircle = parseLeaderData(circleRaw);

    List<CircleLeaderEntity> deduplicate(List<CircleLeaderEntity> input) {
      final List<CircleLeaderEntity> unique = [];
      final Set<String> keys = {};
      for (var l in input) {
        final key =
            '${l.name.toLowerCase().trim()}_${l.role.toLowerCase().trim()}';
        if (!keys.contains(key)) {
          keys.add(key);
          unique.add(l);
        }
      }
      return unique;
    }

    List<CircleLeaderEntity> finalRegional = deduplicate(parsedRegional);
    List<CircleLeaderEntity> finalCircle = deduplicate(parsedCircle);

    if (finalRegional.isEmpty) {
      if (founderNameStr.isNotEmpty) {
        finalRegional.add(
          CircleLeaderEntity(
            id: founderIdStr,
            role: 'Founder',
            name: founderNameStr,
            city: founderCity,
            company: founderCompanyStr,
            avatar: extractAvatar(founderJson),
          ),
        );
      }
      if (dedNameStr.isNotEmpty) {
        finalRegional.add(
          CircleLeaderEntity(
            id: dedIdStr,
            role: 'DED',
            name: dedNameStr,
            city: dedCity,
            company: dedCompanyStr,
            avatar: extractAvatar(dedJson),
          ),
        );
      }
    }

    if (finalCircle.isEmpty) {
      if (directorNameStr.isNotEmpty) {
        finalCircle.add(
          CircleLeaderEntity(
            id: directorIdStr,
            role: 'Circle Director',
            name: directorNameStr,
            city: directorCity,
            company: directorCompanyStr,
            avatar: extractAvatar(directorJson),
          ),
        );
      }
      if (industryDirectorNameStr.isNotEmpty) {
        finalCircle.add(
          CircleLeaderEntity(
            id: industryDirectorIdStr,
            role: 'Industry Director',
            name: industryDirectorNameStr,
            city: industryDirectorCity,
            company: industryDirectorCompanyStr,
            avatar: extractAvatar(industryDirectorJson),
          ),
        );
      }
    }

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
      isJoined:
          json['is_member'] == true ||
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
      founderName: founderNameStr,
      founderId: founderIdStr,
      founderCity: founderCity,
      founderCompany: founderCompanyStr,
      directorName: directorNameStr,
      directorId: directorIdStr,
      directorCity: directorCity,
      directorCompany: directorCompanyStr,
      industryDirectorName: industryDirectorNameStr,
      industryDirectorId: industryDirectorIdStr,
      industryDirectorCity: industryDirectorCity,
      industryDirectorCompany: industryDirectorCompanyStr,
      dedName: dedNameStr,
      dedId: dedIdStr,
      dedCity: dedCity,
      dedCompany: dedCompanyStr,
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
          <CircleCategoryModel>[],
      regionalLeadership: finalRegional,
      circleLeadership: finalCircle,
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
