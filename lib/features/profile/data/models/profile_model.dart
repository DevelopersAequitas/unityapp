import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/utils/media_url_utils.dart';

class ProfileModel extends ProfileEntity {
  ProfileModel({
    required super.id,
    super.peerId,
    super.publicProfileSlug,
    required super.fullName,
    required super.username,
    required super.bio,
    super.longBioHtml,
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
    super.businessType,
    super.about,
    super.gender,
    super.dob,
    super.anniversaryDate,
    super.experienceYears,
    super.experienceSummary,
    super.city,
    super.state,
    super.country,
    super.preferredLanguage,
    super.timezone,
    super.businessLogoId,
    super.mainBusinessCategoryId,
    super.businessCategoryId,
    super.businessSubCategory,
    super.companyType,
    super.yearOfEstablishment,
    super.annualRevenueRange,
    super.numberOfEmployees,
    super.gstNumber,
    super.businessWebsite,
    super.superpower,
    super.iCanHelpWith = const [],
    super.iAmLookingFor = const [],
    super.businessKeywords = const [],
    super.productsServicesOffered,
    super.secondaryMobile,
    super.linkedinProfile,
    super.instagramHandle,
    super.twitterHandle,
    super.facebookProfile,
    super.youtubeChannel,
    super.otherWebsite,
    super.contactVisibility,
    super.businessAddress,
    super.businessCity,
    super.businessState,
    super.businessPincode,
    super.businessCountry,
    super.googleMapsLatitude,
    super.googleMapsLongitude,
    super.industriesOfInterest = const [],
    super.collaborationGoals = const [],
    super.preferredMeetingFormat,
    super.willingToMentor = false,
    super.openToCrossCityCollaboration = false,
    super.openToSpeakingAtEvents = false,
    super.skills = const [],
    super.interests = const [],
    super.socialLinks,
    super.profilePhotoId,
    super.coverPhotoId,
    super.introVideoId,
    super.introVideoUrl,
    super.membershipStatus,
    super.membershipStatusLabel,
    super.membershipPlanName,
    super.membershipPlanId,
    super.membershipPlanSlug,
    super.membershipStartsAt,
    super.membershipEndsAt,
    super.membershipExpiry,
    super.medalRank,
    super.referralCode,
    super.joinedCircles = const [],
    super.awards = const [],
    super.rewards = const [],
    super.goals = const [],
    super.achievements = const [],
    super.connectionsCount = 0,
    super.followersCount = 0,
    super.followingCount = 0,
    super.meetingsDoneCount = 0,
    super.connectionStatus,
    super.email,
    super.phone,
    super.emailPrivacy = false,
    super.phonePrivacy = false,
    super.media = const [],
    super.coinsBalance = 0,
    super.lifeImpactedCount = 0,
    super.creativesCount = 0,
    super.category,
    super.isBookmark = false,
    super.isVerifiedPeer = false,
    super.isSponsoredMember = false,
    super.pincode,
    super.storyLink,
    super.title,
    super.meaningAndVibe,
    super.contributionAwardName,
    super.contributionRecognition,
    super.communityDirectoryListing,
    super.introducerId,
    super.introducerName,
    super.introducerAvatar,
    super.introducerDesignation,
    super.introducerCompany,
  });

  static int _parseExactInt(Map data, List<String> exactKeys) {
    for (final key in exactKeys) {
      if (data.containsKey(key) && data[key] != null) {
        final parsed = int.tryParse(data[key].toString());
        if (parsed != null) return parsed;
      }
      if (data['user'] is Map && (data['user'] as Map).containsKey(key) && (data['user'] as Map)[key] != null) {
        final parsed = int.tryParse(((data['user'] as Map)[key]).toString());
        if (parsed != null) return parsed;
      }
      if (data['data'] is Map && (data['data'] as Map).containsKey(key) && (data['data'] as Map)[key] != null) {
        final parsed = int.tryParse(((data['data'] as Map)[key]).toString());
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  static int _deepFindIntKey(Map data, List<String> substrings) {
    int? search(Map m) {
      for (var sub in substrings) {
        for (var key in m.keys) {
          if (key.toString().toLowerCase().contains(sub)) {
            var val = m[key];
            if (val is int) return val;
            var parsed = int.tryParse(val?.toString() ?? '');
            if (parsed != null) return parsed;
          }
        }
      }
      for (var val in m.values) {
        if (val is Map) {
          var res = search(val);
          if (res != null) return res;
        }
      }
      return null;
    }
    return search(data) ?? 0;
  }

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

    DateTime? anniversaryDate;
    final anniversaryRaw = profileData['anniversary_date'];
    if (anniversaryRaw != null) {
      anniversaryDate = DateTime.tryParse(anniversaryRaw.toString());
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

    String? categoryName;
    final categories = profileData['categories'] ?? json['categories'];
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

    List<String> parseList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e?.toString().trim())
            .whereType<String>()
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    }

    List<String> skills = parseList(profileData['skills']);
    List<String> interests = parseList(profileData['interests']);
    List<String> awards = parseList(
      profileData['awards'] ?? profileData['awards_won'],
    );
    List<String> rewards = parseList(
      profileData['rewards'] ?? profileData['rewards_earned'],
    );
    List<String> goals = parseList(
      profileData['goals'] ?? profileData['my_goals'],
    );
    List<String> achievements = parseList(
      profileData['achievements'] ?? profileData['major_achievements'],
    );
    List<String> businessKeywords = parseList(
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
    final circlesRaw =
        forDates['circle_memberships'] ??
        forDates['joined_circles'] ??
        forDates['circles'];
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
                            entryMap['circle_id'] ??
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
                  entryMap['expires_at'] ??
                      entryMap['ends_at'] ??
                      entryMap['expiry_at'] ??
                      circleMap['expires_at'] ??
                      circleMap['ends_at'],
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

    List<String> collaborationGoals = parseList(
      profileData['collaboration_goals'] ??
          profileData['collaboration_preferences'],
    );
    List<String> industriesOfInterest = parseList(
      profileData['industries_of_interest'] ??
          profileData['interested_industries'],
    );

    List<ProfileMediaEntity> media = [];
    final mediaRaw = profileData['media'];
    if (mediaRaw is List) {
      media = mediaRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => ProfileMediaEntity.fromJson(e))
          .toList();
    }

    final introducerRaw = profileData['introduced_by_user'] ??
        profileData['introducer'] ??
        profileData['influencer'] ??
        profileData['introduced_by'];

    String? introducerId;
    String? introducerName;
    String? introducerAvatar;
    String? introducerDesignation;
    String? introducerCompany;

    if (introducerRaw is Map) {
      final introducerMap = Map<String, dynamic>.from(introducerRaw);
      introducerId = (introducerMap['id'] ?? introducerMap['user_id'])?.toString();
      final u = introducerMap['user'] is Map
          ? Map<String, dynamic>.from(introducerMap['user'])
          : introducerMap;
      introducerName = (u['display_name'] ??
              u['name'] ??
              u['full_name'] ??
              '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}')
          .toString()
          .trim();
      if (introducerName.isEmpty) introducerName = 'Influencer';
      introducerAvatar =
          (u['profile_photo_url'] ?? u['avatar'] ?? u['profile_photo'])
              ?.toString();
      introducerDesignation = u['designation']?.toString();
      introducerCompany =
          (u['company_name'] ?? u['company'])?.toString();
    } else if (introducerRaw is String && introducerRaw.isNotEmpty) {
      introducerName = introducerRaw;
    }

    String? cityParsed = (profileData['city'] is Map
            ? profileData['city']['name']?.toString()
            : profileData['city']?.toString()) ??
        (profileData['city_of_residence'] is Map
            ? profileData['city_of_residence']['name']?.toString()
            : profileData['city_of_residence']?.toString());

    String? stateParsed = profileData['state'] is Map
        ? profileData['state']['name']?.toString()
        : profileData['state']?.toString();

    String? countryParsed = profileData['country'] is Map
        ? profileData['country']['name']?.toString()
        : profileData['country']?.toString();

    if (cityParsed != null && cityParsed.contains(',')) {
      final parts = cityParsed
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) {
        cityParsed = parts[0];
        if (stateParsed == null || stateParsed.isEmpty) {
          if (parts.length >= 3) stateParsed = parts[1];
        }
        if (countryParsed == null || countryParsed.isEmpty) {
          if (parts.length >= 2) countryParsed = parts.last;
        }
      }
    }

    final planObj = profileData['membership_plan'] ??
        json['membership_plan'] ??
        profileData['plan'] ??
        json['plan'] ??
        profileData['current_subscription']?['membership_plan'] ??
        json['current_subscription']?['membership_plan'] ??
        profileData['subscription']?['membership_plan'] ??
        json['subscription']?['membership_plan'] ??
        profileData['membership']?['membership_plan'] ??
        json['membership']?['membership_plan'] ??
        forDates['membership_plan'];

    String? parsedPlanName;
    if (planObj is Map) {
      parsedPlanName = (planObj['name'] ?? planObj['title'] ?? planObj['plan_name'])?.toString();
    } else if (planObj is String &&
        planObj.isNotEmpty &&
        !planObj.toLowerCase().contains('free_trial')) {
      parsedPlanName = planObj;
    }
    parsedPlanName ??= (profileData['membership_plan_name'] ??
            json['membership_plan_name'] ??
            profileData['plan_name'] ??
            json['plan_name'] ??                                                                                                                                       
            profileData['current_plan_name'] ??
            json['current_plan_name'] ??
            (isOwnProfile ? AccessControlService.membershipPlanName : null))
        ?.toString();

    String? parsedPlanSlug;
    if (planObj is Map) {
      parsedPlanSlug = (planObj['slug'] ?? planObj['code'] ?? planObj['plan_code'])?.toString();
    }
    parsedPlanSlug ??= (profileData['membership_plan_slug'] ??
            json['membership_plan_slug'] ??
            profileData['plan_slug'] ??
            json['plan_slug'] ??
            profileData['zoho_plan_code'] ??
            json['zoho_plan_code'] ??
            profileData['plan_code'] ??
            json['plan_code'] ??
            (isOwnProfile ? AccessControlService.zohoPlanCode : null))
        ?.toString();

    String? parsedPlanId;
    if (planObj is Map) {
      parsedPlanId = (planObj['id'] ?? planObj['plan_id'])?.toString();
    }
    parsedPlanId ??= (profileData['membership_plan_id'] ??
            json['membership_plan_id'] ??
            profileData['plan_id'] ??
            json['plan_id'] ??
            (isOwnProfile ? AccessControlService.membershipPlanId : null))
        ?.toString();

    return ProfileModel(
      id: profileData['id']?.toString() ?? '1',
      peerId: profileData['peer_id']?.toString(),
      publicProfileSlug: profileData['public_profile_slug']?.toString(),
      fullName:
          profileData['display_name']?.toString() ??
          profileData['name']?.toString() ??
          profileData['full_name']?.toString() ??
          profileData['fullName']?.toString() ??
          '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'
              .trim(),
      username: profileData['username']?.toString() ?? '@user',
      bio: bio,
      longBioHtml: profileData['long_bio_html']?.toString(),
      avatar: _extractProfilePhotoUrl(profileData),
      location: locationStr,
      website: profileData['website']?.toString(),
      posts: profileData['posts'] is int
          ? profileData['posts']
          : (profileData['posts_count'] is int
              ? profileData['posts_count']
              : (int.tryParse(profileData['posts']?.toString() ?? '0') ??
                  int.tryParse(profileData['posts_count']?.toString() ?? '0') ??
                  0)),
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
      businessType: profileData['business_type']?.toString() ??
          (profileData['main_business_category'] is Map
              ? profileData['main_business_category']['name']?.toString()
              : profileData['main_business_category']?.toString()),
      about: (profileData['about'] ?? profileData['bio'])?.toString() ?? bio,
      gender: profileData['gender']?.toString(),
      dob: dob,
      anniversaryDate: anniversaryDate,
      experienceYears: experienceYears,
      experienceSummary: experienceSummary,
      city: cityParsed,
      state: stateParsed,
      country: countryParsed,
      preferredLanguage: profileData['preferred_language']?.toString(),
      timezone: profileData['timezone']?.toString(),

      businessLogoId: profileData['business_logo_id']?.toString(),
      mainBusinessCategoryId:
          profileData['main_business_category_id']?.toString(),
      businessCategoryId: profileData['business_category_id']?.toString(),
      businessSubCategory: profileData['business_sub_category']?.toString() ??
          (profileData['business_category'] is Map
              ? profileData['business_category']['name']?.toString()
              : profileData['business_category']?.toString()),
      companyType: profileData['company_type']?.toString(),
      yearOfEstablishment: profileData['year_of_establishment'] is int
          ? profileData['year_of_establishment']
          : int.tryParse(
              profileData['year_of_establishment']?.toString() ?? '',
            ),
      annualRevenueRange: profileData['annual_revenue_range']?.toString() ??
          profileData['turnover_range']?.toString(),
      numberOfEmployees: profileData['number_of_employees']?.toString(),
      gstNumber: profileData['gst_number']?.toString(),
      businessWebsite: profileData['business_website']?.toString(),

      superpower: profileData['superpower']?.toString(),
      iCanHelpWith: parseList(profileData['i_can_help_with']),
      iAmLookingFor: parseList(profileData['i_am_looking_for']),
      businessKeywords: businessKeywords,
      productsServicesOffered: profileData['products_services_offered']
          ?.toString(),
      secondaryMobile: profileData['secondary_mobile']?.toString(),

      linkedinProfile: profileData['linkedin_profile']?.toString(),
      instagramHandle: profileData['instagram_handle']?.toString(),
      twitterHandle: profileData['twitter_handle']?.toString(),
      facebookProfile: profileData['facebook_profile']?.toString(),
      youtubeChannel: profileData['youtube_channel']?.toString(),
      otherWebsite: profileData['other_website']?.toString(),
      contactVisibility: profileData['contact_visibility']?.toString(),

      businessAddress: profileData['business_address']?.toString(),
      businessCity: profileData['business_city']?.toString(),
      businessState: profileData['business_state']?.toString(),
      businessPincode: profileData['business_pincode']?.toString(),
      businessCountry: profileData['business_country']?.toString(),
      googleMapsLatitude: profileData['google_maps_latitude'] is num
          ? (profileData['google_maps_latitude'] as num).toDouble()
          : double.tryParse(
              profileData['google_maps_latitude']?.toString() ?? '',
            ),
      googleMapsLongitude: profileData['google_maps_longitude'] is num
          ? (profileData['google_maps_longitude'] as num).toDouble()
          : double.tryParse(
              profileData['google_maps_longitude']?.toString() ?? '',
            ),

      industriesOfInterest: industriesOfInterest,
      collaborationGoals: collaborationGoals,
      preferredMeetingFormat: profileData['preferred_meeting_format']
          ?.toString(),
      willingToMentor:
          profileData['willing_to_mentor'] == 1 ||
          profileData['willing_to_mentor'] == true,
      openToCrossCityCollaboration:
          profileData['open_to_cross_city_collaboration'] == 1 ||
          profileData['open_to_cross_city_collaboration'] == true,
      openToSpeakingAtEvents:
          profileData['open_to_speaking_at_events'] == 1 ||
          profileData['open_to_speaking_at_events'] == true,

      skills: skills,
      interests: interests,
      socialLinks: socialLinks,
      membershipStatus: profileData['membership_status']?.toString(),
      membershipStatusLabel: profileData['membership_status_label']?.toString(),
      membershipPlanName: parsedPlanName,
      membershipPlanId: parsedPlanId,
      membershipPlanSlug: parsedPlanSlug,
      membershipStartsAt: profileData['membership_starts_at'] != null
          ? DateTime.tryParse(profileData['membership_starts_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: false),
      membershipEndsAt: profileData['membership_ends_at'] != null
          ? DateTime.tryParse(profileData['membership_ends_at'].toString())
          : membershipDateFromProfileMap(forDates, isEnd: true),
      membershipExpiry: profileData['membership_expiry'] != null
          ? DateTime.tryParse(profileData['membership_expiry'].toString())
          : null,
      medalRank:
          profileData['medal_rank']?.toString() ??
          profileData['rank']?.toString() ??
          profileData['medalRank']?.toString(),
      profilePhotoId: _parsePhotoId(
          profileData['profile_photo_id']?.toString(),
          _extractProfilePhotoUrl(profileData)),
      coverPhotoId: _parsePhotoId(
          profileData['cover_photo_id']?.toString(),
          extractCoverPhotoUrl(profileData)),
      introVideoId: (() {
        if (profileData['intro_video'] is Map) {
          return profileData['intro_video']['id']?.toString();
        }
        if (profileData['intro_video'] is String) {
          return profileData['intro_video'].toString();
        }
        return _parsePhotoId(
            profileData['intro_video_id']?.toString() ??
                profileData['profile_video_id']?.toString(),
            profileData['intro_video_url']?.toString() ??
                profileData['profile_video_url']?.toString());
      })(),
      introVideoUrl: (() {
        if (profileData['intro_video'] is Map) {
          final url = profileData['intro_video']['url']?.toString() ??
              profileData['intro_video']['path']?.toString();
          if (url != null && url.isNotEmpty) return url;
          final id = profileData['intro_video']['id']?.toString();
          if (id != null && id.isNotEmpty) {
            return MediaUrlUtils.resolveMediaUrl(id);
          }
        }
        if (profileData['intro_video'] is String) {
          return profileData['intro_video'].toString();
        }
        final directUrl = profileData['intro_video_url']?.toString() ??
            profileData['profile_video_url']?.toString();
        if (directUrl != null && directUrl.isNotEmpty) return directUrl;
        final directId = profileData['intro_video_id']?.toString() ??
            profileData['profile_video_id']?.toString();
        if (directId != null && directId.isNotEmpty) {
          return MediaUrlUtils.resolveMediaUrl(directId);
        }
        return null;
      })(),
      referralCode:
          profileData['referral_code']?.toString() ??
          profileData['referralCode']?.toString(),
      joinedCircles: joinedCircles,
      awards: awards,
      rewards: rewards,
      goals: goals,
      achievements: achievements,
      isFollowing: profileData['is_following'] ?? false,
      connectionsCount: _deepFindIntKey(profileData, ['connection']),
      followersCount: _deepFindIntKey(profileData, ['follower']),
      followingCount: _deepFindIntKey(profileData, ['following']),
      meetingsDoneCount: _deepFindIntKey(profileData, ['meeting']),
      coinsBalance: _parseExactInt(profileData, ['coins_balance', 'coins', 'user_coins', 'total_coins']),
      lifeImpactedCount: _parseExactInt(profileData, [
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
      ]),
      creativesCount: _deepFindIntKey(profileData, ['creative']),
      connectionStatus:
          profileData['connection_status']?.toString() ??
          profileData['connectionStatus']?.toString(),
      email: profileData['email']?.toString(),
      phone: profileData['phone']?.toString(),
      emailPrivacy:
          profileData['email_privacy'] == 1 ||
          profileData['email_privacy'] == true,
      phonePrivacy:
          profileData['mobile_privacy'] == 1 ||
          profileData['mobile_privacy'] == true,
      media: media,
      category: categoryName ?? profileData['category']?.toString(),
      isBookmark: profileData['is_bookmark'] == true || profileData['is_bookmarked'] == true,
      isVerifiedPeer: profileData['is_verified_peer'] == true ||
          profileData['is_verified'] == true ||
          json['is_verified_peer'] == true ||
          json['is_verified'] == true,
      isSponsoredMember: profileData['is_sponsored_member'] == true ||
          profileData['is_sponsored_member'] == 1,
      pincode: profileData['pincode']?.toString(),
      storyLink: profileData['story_link']?.toString(),
      title: profileData['title']?.toString(),
      meaningAndVibe: profileData['meaning_and_vibe']?.toString(),
      contributionAwardName: profileData['contribution_award_name']?.toString(),
      contributionRecognition: profileData['contribution_recognition']?.toString(),
      communityDirectoryListing: profileData['community_directory_listing']?.toString(),
      introducerId: introducerId,
      introducerName: introducerName,
      introducerAvatar: introducerAvatar,
      introducerDesignation: introducerDesignation,
      introducerCompany: introducerCompany,
    );
  }

  static Map<String, dynamic> _extractProfilePayload(dynamic data) {
    if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is Map) {
        return Map<String, dynamic>.from(first);
      }
    }
    if (data is! Map) return <String, dynamic>{};
    final m = Map<String, dynamic>.from(data);
    final inner = m['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    if (inner is List && inner.isNotEmpty) {
      final first = inner.first;
      if (first is Map) {
        return Map<String, dynamic>.from(first);
      }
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
        profileData['profile_image_url']?.toString() ??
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

  static String? _parsePhotoId(String? id, String? urlOrPath) {
    if (id != null && id.isNotEmpty) {
      if (id.startsWith('file://')) {
        final possibleId = id.replaceFirst('file:///', '').replaceFirst('file://', '');
        if (possibleId.contains('-') && possibleId.length >= 32) {
          return possibleId;
        }
      }
      return id;
    }
    if (urlOrPath == null || urlOrPath.isEmpty) return null;
    if (urlOrPath.contains('/files/')) {
      final parts = urlOrPath.split('/files/');
      if (parts.length > 1) {
        final possibleId = parts[1].split('?').first;
        if (possibleId.isNotEmpty) {
          return possibleId;
        }
      }
    }
    if (urlOrPath.startsWith('file://')) {
      final possibleId = urlOrPath.replaceFirst('file:///', '').replaceFirst('file://', '');
      if (possibleId.contains('-') && possibleId.length >= 32) {
        return possibleId;
      }
    }
    if (!urlOrPath.startsWith('http')) {
      return urlOrPath;
    }
    return null;
  }
}
