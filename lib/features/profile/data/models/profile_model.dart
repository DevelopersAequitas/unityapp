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
    super.isOwnProfile = true,
    super.isFollowing = false,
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
    super.joinedCircles,
    super.awards,
    super.rewards,
    super.goals,
    super.achievements,
    super.businessKeywords,
    super.connectionsCount,
    super.followersCount,
    super.meetingsDoneCount,
    super.connectionStatus,
    super.email,
    super.phone,
    super.emailPrivacy = false,
    super.phonePrivacy = false,
  });

  factory ProfileModel.fromJson(
    Map<String, dynamic> json, {
    bool isOwnProfile = true,
  }) {
    final profileData = _extractProfilePayload(json);
    final forDates = _mergeProfilePayloadForDateLookup(json);

    final bio =
        profileData['short_bio']?.toString() ??
        profileData['bio']?.toString() ??
        profileData['about']?.toString() ??
        '';

    DateTime? dob;
    final dobRaw =
        profileData['dob'] ??
        profileData['date_of_birth'] ??
        profileData['birth_date'];
    if (dobRaw != null) {
      dob = DateTime.tryParse(dobRaw.toString());
    }

    int? experienceYears;
    final expYearsRaw =
        profileData['experience_years'] ??
        profileData['years_of_experience'] ??
        profileData['experience'];
    if (expYearsRaw is int) {
      experienceYears = expYearsRaw;
    } else if (expYearsRaw != null) {
      experienceYears = int.tryParse(expYearsRaw.toString());
    }

    String? experienceSummary =
        profileData['experience_summary']?.toString() ??
        profileData['experienceDescription']?.toString() ??
        profileData['experience_description']?.toString();

    List<String> _parseList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e?.toString().trim())
            .whereType<String>()
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    }

    List<String> skills = _parseList(profileData['skills']);
    List<String> interests = _parseList(profileData['interests']);
    List<String> awards = _parseList(
      profileData['awards'] ?? profileData['awards_won'],
    );
    List<String> rewards = _parseList(
      profileData['rewards'] ?? profileData['rewards_earned'],
    );
    List<String> goals = _parseList(
      profileData['goals'] ?? profileData['my_goals'],
    );
    List<String> achievements = _parseList(
      profileData['achievements'] ?? profileData['major_achievements'],
    );
    List<String> businessKeywords = _parseList(
      profileData['business_keywords'] ??
          profileData['keywords'] ??
          profileData['tags'],
    );

    String? locationStr = profileData['location']?.toString();
    if (locationStr == null || locationStr.isEmpty) {
      final cityData = profileData['city'];
      if (cityData is Map) {
        locationStr = cityData['name']?.toString();
      } else if (cityData != null) {
        locationStr = cityData.toString();
      } else {
        locationStr = profileData['city_id']?.toString();
      }
    }

    ProfileSocialLinks? socialLinks;
    if (profileData['social_links'] is Map) {
      final linksMap = profileData['social_links'] as Map;
      socialLinks = ProfileSocialLinks(
        linkedin: linksMap['linkedin']?.toString(),
        facebook: linksMap['facebook']?.toString(),
        instagram: linksMap['instagram']?.toString(),
        website: linksMap['website']?.toString(),
      );
    }

    List<CircleJoinEntity> joinedCircles = const [];
    final circlesRaw = forDates['joined_circles'] ?? forDates['circles'];
    if (circlesRaw is List) {
      joinedCircles = circlesRaw
          .map((e) {
            if (e is Map) {
              final circle = e['circle'] ?? e;
              final circleMap = circle is Map
                  ? circle as Map<String, dynamic>
                  : <String, dynamic>{};
              final entryMap = e as Map<String, dynamic>;

              return CircleJoinEntity(
                id:
                    (circleMap['id'] ??
                            circleMap['circle_id'] ??
                            entryMap['id'] ??
                            '')
                        .toString(),
                name:
                    (circleMap['name'] ??
                            circleMap['title'] ??
                            circleMap['display_name'] ??
                            entryMap['circle_name'] ??
                            'Joined Circle')
                        .toString(),
                logoUrl:
                    (circleMap['logo_url'] ??
                            circleMap['logo'] ??
                            circleMap['image_url'] ??
                            circleMap['image'] ??
                            circleMap['icon'] ??
                            circleMap['profile_photo_url'])
                        ?.toString(),
                joinedAt:
                    parseApiDateTime(
                      entryMap['joined_at'] ??
                          entryMap['created_at'] ??
                          circleMap['joined_at'] ??
                          circleMap['created_at'],
                    ) ??
                    DateTime.now(),
                endsAt: parseApiDateTime(
                  entryMap['ends_at'] ??
                      entryMap['expires_at'] ??
                      entryMap['expiry_at'] ??
                      circleMap['ends_at'] ??
                      circleMap['expires_at'],
                ),
              );
            }
            return null;
          })
          .whereType<CircleJoinEntity>()
          .toList();
    }

    // Fallback for single circle participation dates
    if (joinedCircles.isEmpty) {
      final joinedAt = parseApiDateTime(
        forDates['circle_joined_at'] ?? forDates['circle_start_at'],
      );
      final endsAt = parseApiDateTime(
        forDates['circle_expires_at'] ?? forDates['circle_end_at'],
      );
      if (joinedAt != null) {
        joinedCircles = [
          CircleJoinEntity(
            id: (forDates['circle_id'] ?? 'primary').toString(),
            name:
                (forDates['circle_name'] ??
                        (forDates['circle'] is Map
                            ? forDates['circle']['name']
                            : null) ??
                        'Joined Circle')
                    .toString(),
            logoUrl:
                (forDates['circle_logo'] ??
                        forDates['logo'] ??
                        forDates['circle_image'] ??
                        (forDates['circle'] is Map
                            ? (forDates['circle']['logo_url'] ??
                                  forDates['circle']['logo'])
                            : null))
                    ?.toString(),
            joinedAt: joinedAt,
            endsAt: endsAt,
          ),
        ];
      }
    }

    return ProfileModel(
      id: profileData['id']?.toString() ?? '1',
      fullName:
          profileData['display_name']?.toString() ??
          '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'
              .trim(),
      username: profileData['username']?.toString() ?? '@user',
      bio: bio,
      avatar: _extractProfilePhotoUrl(profileData),
      location: locationStr,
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
      socialLinks: socialLinks,
      membershipStatus: profileData['membership_status']?.toString(),
      membershipStartsAt: profileData['membership_starts_at'] != null
          ? DateTime.tryParse(profileData['membership_starts_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: false),
      membershipEndsAt: profileData['membership_ends_at'] != null
          ? DateTime.tryParse(profileData['membership_ends_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: true),
      medalRank:
          profileData['medal_rank']?.toString() ??
          profileData['rank']?.toString() ??
          profileData['medalRank']?.toString(),
      coverPhotoId: extractCoverPhotoUrl(profileData),
      referralCode:
          profileData['referral_code']?.toString() ??
          profileData['referralCode']?.toString(),
      joinedCircles: joinedCircles,
      awards: awards,
      rewards: rewards,
      goals: goals,
      achievements: achievements,
      businessKeywords: businessKeywords,
      isFollowing: profileData['is_following'] ?? false,
      connectionsCount:
          profileData['connections_count'] is int
              ? profileData['connections_count']
              : (int.tryParse(profileData['connections_count']?.toString() ?? '0') ??
                  (profileData['connections'] is int
                      ? profileData['connections']
                      : 0)),
      followersCount:
          profileData['followers_count'] is int
              ? profileData['followers_count']
              : (int.tryParse(profileData['followers_count']?.toString() ?? '0') ?? 0),
      meetingsDoneCount:
          profileData['meetings_done_count'] is int
              ? profileData['meetings_done_count']
              : (int.tryParse(profileData['meetings_done_count']?.toString() ?? '0') ?? 0),
      connectionStatus:
          profileData['connection_status']?.toString() ??
          profileData['connectionStatus']?.toString(),
      email: profileData['email']?.toString(),
      phone: profileData['phone']?.toString(),
      emailPrivacy: profileData['email_privacy'] == 1 || profileData['email_privacy'] == true,
      phonePrivacy: profileData['mobile_privacy'] == 1 || profileData['mobile_privacy'] == true,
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

  static Map<String, dynamic> _mergeProfilePayloadForDateLookup(
    dynamic rawData,
  ) {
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
    String? url;
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      url = profilePhoto['url']?.toString();
    }

    url ??=
        profileData['profile_photo_url']?.toString() ??
        profileData['avatar_url']?.toString() ??
        profileData['avatar']?.toString();

    return url ?? '';
  }

  static String? extractCoverPhotoUrl(Map<String, dynamic> profileData) {
    String? url;
    if (profileData['cover_photo'] is Map<String, dynamic>) {
      final coverPhoto = profileData['cover_photo'] as Map<String, dynamic>;
      url = coverPhoto['url']?.toString();
    }

    url ??=
        profileData['cover_photo_url']?.toString() ??
        profileData['cover_url']?.toString();

    return url;
  }
}
