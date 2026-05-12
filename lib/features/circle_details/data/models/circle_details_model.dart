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
    super.directorName = '',
    super.directorCity = '',
    super.directorCompany = '',
    super.industryDirectorName = '',
    super.industryDirectorCity = '',
    super.industryDirectorCompany = '',
    super.stage = '',
    super.ranking = '',
    super.members = const [],
    super.categories = const [],
  });

  factory CircleDetailsModel.fromJson(Map<String, dynamic> json) {
    final cityObj = json['city'];
    final List<dynamic> industryTags = json['industry_tags'] is List ? json['industry_tags'] : [];
    final founderJson = json['founder'];
    final directorJson = json['director'];
    final dedJson = json['ded'] ?? json['industry_director'];
    final rankingJson = json['circle_ranking'];

    return CircleDetailsModel(
      id: (json['id'] ?? json['circle_id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? 'Circle').toString(),
      tagline: (json['tagline'] ?? json['subtitle'] ?? '').toString(),
      bannerColor: (json['banner_color'] ?? json['color'] ?? 'purple').toString(),
      icon: (json['icon'] ?? 'project').toString(),
      memberCount: _parseInt(json['member_count']) ?? _parseInt(json['members_count']) ?? _parseInt(json['members']) ?? 0,
      activityFrequency: (json['meeting_frequency'] ?? json['activity_frequency'] ?? '').toString(),
      description: (json['description'] ?? json['details'] ?? '').toString(),
      isJoined: json['is_member'] == true,
      type: (json['type'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      industryTag: industryTags.isNotEmpty ? industryTags.join(', ') : (json['industry_tag'] ?? json['industry'] ?? '').toString(),
      launchDate: (json['launch_date'] ?? '').toString(),
      meetingDate: (json['meeting_date'] ?? '').toString(),
      meetingRepeat: (json['meeting_repeat'] ?? '').toString(),
      cityState: cityObj is Map<String, dynamic> ? '${cityObj['name'] ?? ''}, ${cityObj['state'] ?? ''}' : (json['city_state'] ?? json['location'] ?? '').toString(),
      founderName: founderJson is Map<String, dynamic> ? (founderJson['display_name'] ?? founderJson['name'] ?? '') : (json['founder_name'] ?? '').toString(),
      founderCity: founderJson is Map<String, dynamic> ? (founderJson['city'] ?? '') : (json['founder_city'] ?? '').toString(),
      founderCompany: founderJson is Map<String, dynamic> ? (founderJson['company_name'] ?? '') : (json['founder_company'] ?? '').toString(),
      directorName: directorJson is Map<String, dynamic> ? (directorJson['name'] ?? directorJson['display_name'] ?? '') : (json['director_name'] ?? '').toString(),
      directorCity: directorJson is Map<String, dynamic> ? (directorJson['city'] ?? '') : (json['director_city'] ?? '').toString(),
      directorCompany: directorJson is Map<String, dynamic> ? (directorJson['company_name'] ?? '') : (json['director_company'] ?? '').toString(),
      industryDirectorName: dedJson is Map<String, dynamic> ? (dedJson['name'] ?? dedJson['display_name'] ?? '') : (json['industry_director_name'] ?? '').toString(),
      industryDirectorCity: dedJson is Map<String, dynamic> ? (dedJson['city'] ?? '') : (json['industry_director_city'] ?? '').toString(),
      industryDirectorCompany: dedJson is Map<String, dynamic> ? (dedJson['company_name'] ?? '') : (json['industry_director_company'] ?? '').toString(),
      stage: (json['circle_stage'] ?? json['stage'] ?? '').toString(),
      ranking: rankingJson is Map<String, dynamic> ? (rankingJson['rank'] ?? '').toString() : (json['ranking'] ?? '').toString(),
      categories: (json['categories'] as List<dynamic>?)
              ?.map((e) => CircleCategoryModel.fromJson(e as Map<String, dynamic>))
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
  });

  factory CircleMemberModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] ?? json;
    final String id = (user['id'] ?? '').toString();
    final String name = (user['name'] ?? '').toString();
    final String designation = (user['designation'] ?? '').toString().trim();
    final String company = (user['company_name'] ?? '').toString().trim();

    String? cityName;
    final profile = user['profile'] is Map ? user['profile'] : null;

    // Recursive helper to find a city name string in various data structures
    String? findCity(dynamic data) {
      if (data == null) return null;
      if (data is Map) {
        // Try common keys for city names
        final val = data['name'] ?? 
                    data['cityName'] ?? 
                    data['city_name'] ?? 
                    data['display_name'] ?? 
                    data['title'] ?? 
                    data['city'] ?? 
                    data['location'];
        
        if (val is Map) return findCity(val); // Recurse if it's another map
        if (val != null && val.toString().trim().isNotEmpty && 
            val.toString().toLowerCase() != 'null' && 
            val.toString() != '0') {
          return val.toString().trim();
        }
      } else if (data is String && data.trim().isNotEmpty && 
                 data.toLowerCase() != 'null' && 
                 data != '0') {
        return data.trim();
      }
      return null;
    }

    // Aggressively search across all possible containers
    cityName = findCity(json['city']) ?? 
               findCity(user['city']) ?? 
               findCity(profile != null ? profile['city'] : null) ??
               findCity(json['location']) ?? 
               findCity(user['location']) ??
               findCity(profile != null ? profile['location'] : null) ??
               findCity(json['city_name']) ?? 
               findCity(user['city_name']) ?? 
               findCity(json['city_state']) ?? 
               findCity(user['city_state']) ??
               findCity(user['cityName']) ??
               findCity(json['user_city']);

    // Capitalize if found
    if (cityName != null && cityName.isNotEmpty) {
      cityName = cityName.split(' ').map((word) {
        if (word.isEmpty) return word;
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      }).join(' ');
    }

    String username = '';
    if (designation.isNotEmpty && company.isNotEmpty) {
      username = '$designation • $company';
    } else if (designation.isNotEmpty) {
      username = designation;
    } else {
      username = company;
    }

    return CircleMemberModel(
      id: id,
      name: name,
      username: username,
      avatar: (user['profile_photo_url'] ?? '').toString(),
      city: cityName,
      role: json['role']?.toString(),
      bio: user['membership_status']?.toString(),
    );
  }
}
