import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/utils/membership_api_dates.dart';

class ProfileModel extends ProfileEntity {
  ProfileModel({
    required super.id,
    required super.fullName,
    required super.username,
    required super.bio,
    required super.avatar,
    super.location,
    super.website,
    required super.posts,
    required super.connections,
    required super.badges,
    super.isOwnProfile,
    super.firstName,
    super.lastName,
    super.companyName,
    super.designation,
    super.about,
    super.gender,
    super.dob,
    super.experienceYears,
    super.experienceSummary,
    super.cityId,
    super.skills,
    super.interests,
    super.socialLinks,
    super.profilePhotoId,
    super.coverPhotoId,
    super.membershipStatus,
    super.membershipStartsAt,
    super.membershipEndsAt,
    super.medalRank,
    super.referralCode,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json, {bool isOwnProfile = true}) {
    final profileData = _extractProfilePayload(json);
    final forDates = _mergeProfilePayloadForDateLookup(json);

    final bio = profileData['short_bio']?.toString() ??
        profileData['bio']?.toString() ??
        profileData['about']?.toString() ??
        '';

    DateTime? dob;
    final dobRaw = profileData['dob'] ??
        profileData['date_of_birth'] ??
        profileData['birth_date'];
    if (dobRaw != null) {
      dob = DateTime.tryParse(dobRaw.toString());
    }

    int? experienceYears;
    final expYearsRaw = profileData['experience_years'] ??
        profileData['years_of_experience'] ??
        profileData['experience'];
    if (expYearsRaw is int) {
      experienceYears = expYearsRaw;
    } else if (expYearsRaw != null) {
      experienceYears = int.tryParse(expYearsRaw.toString());
    }

    String? experienceSummary = profileData['experience_summary']?.toString() ??
        profileData['experienceDescription']?.toString() ??
        profileData['experience_description']?.toString();

    List<String> skills = const [];
    final skillsRaw = profileData['skills'];
    if (skillsRaw is List) {
      skills = skillsRaw
          .map((e) => e?.toString().trim())
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();
    }

    List<String> interests = const [];
    final interestsRaw = profileData['interests'];
    if (interestsRaw is List) {
      interests = interestsRaw
          .map((e) => e?.toString().trim())
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();
    }

    return ProfileModel(
      id: profileData['id']?.toString() ?? '1',
      fullName: profileData['display_name']?.toString() ??
          '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'.trim(),
      username: profileData['username']?.toString() ?? '@user',
      bio: bio,
      avatar: _extractProfilePhotoUrl(profileData),
      location: profileData['location']?.toString(),
      website: profileData['website']?.toString(),
      posts: profileData['posts'] is int
          ? profileData['posts']
          : (int.tryParse(profileData['posts']?.toString() ?? '0') ?? 0),
      connections: profileData['connections'] is int
          ? profileData['connections']
          : (int.tryParse(profileData['connections']?.toString() ?? '0') ?? 0),
      badges: profileData['badges'] is int
          ? profileData['badges']
          : (int.tryParse(profileData['badges']?.toString() ?? '0') ?? 0),
      isOwnProfile: isOwnProfile,
      firstName: profileData['first_name']?.toString(),
      lastName: profileData['last_name']?.toString(),
      companyName: profileData['company_name']?.toString(),
      designation: profileData['designation']?.toString(),
      about: (profileData['about'] ?? profileData['bio'])?.toString() ?? bio,
      gender: profileData['gender']?.toString(),
      dob: dob,
      experienceYears: experienceYears,
      experienceSummary: experienceSummary,
      skills: skills,
      interests: interests,
      membershipStatus: profileData['membership_status']?.toString(),
      membershipStartsAt: profileData['membership_starts_at'] != null
          ? DateTime.tryParse(profileData['membership_starts_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: false),
      membershipEndsAt: profileData['membership_ends_at'] != null
          ? DateTime.tryParse(profileData['membership_ends_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: true),
      medalRank: profileData['medal_rank']?.toString() ??
          profileData['rank']?.toString() ??
          profileData['medalRank']?.toString(),
      coverPhotoId: extractCoverPhotoUrl(profileData),
      referralCode: profileData['referral_code']?.toString() ??
          profileData['referralCode']?.toString(),
    );
  }

  static Map<String, dynamic> _extractProfilePayload(dynamic data) {
    if (data is! Map) return <String, dynamic>{};
    final m = Map<String, dynamic>.from(data);
    final inner = m['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    return m;
  }

  static Map<String, dynamic> _mergeProfilePayloadForDateLookup(dynamic rawData) {
    final extracted = _extractProfilePayload(rawData);
    if (rawData is! Map) return extracted;
    final outer = Map<String, dynamic>.from(rawData);
    final merged = Map<String, dynamic>.from(extracted);
    outer.forEach((k, v) {
      if (!merged.containsKey(k)) merged[k] = v;
    });
    return merged;
  }

  static String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      final url = profilePhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }
    final url = profileData['profile_photo_url']?.toString() ??
        profileData['avatar_url']?.toString() ??
        profileData['avatar']?.toString();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return url;
    }
    return 'assets/peersuser.png';
  }

  static String? extractCoverPhotoUrl(Map<String, dynamic> profileData) {
    if (profileData['cover_photo'] is Map<String, dynamic>) {
      final coverPhoto = profileData['cover_photo'] as Map<String, dynamic>;
      final url = coverPhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }
    final direct = profileData['cover_photo_url']?.toString() ??
        profileData['cover_url']?.toString();
    if (direct != null && direct.isNotEmpty && direct.startsWith('http')) {
      return direct;
    }
    return null;
  }
}
