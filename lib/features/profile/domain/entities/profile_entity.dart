import 'package:flutter/material.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/core/constants/app_environment.dart';

class ProfileEntity {
  final String id;
  final String? peerId;
  final String? publicProfileSlug;
  final String fullName;
  final String username;
  final String bio;
  final String? longBioHtml;
  final String avatar;
  final String? location;
  final String? website;
  final int posts;
  final int connections;
  final int badges;
  final bool isOwnProfile;
  final bool isFollowing;
  final String? email;
  final String? phone;
  final bool emailPrivacy;
  final bool phonePrivacy;

  // New professional fields
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? designation;
  final String? businessType;
  final String? about;
  final String? gender;
  final DateTime? dob;
  final DateTime? anniversaryDate;
  final int? experienceYears;
  final String? experienceSummary;
  final String? city;
  final String? state;
  final String? country;
  final String? preferredLanguage;
  final String? timezone;

  // Business details
  final String? businessLogoId;
  final String? mainBusinessCategoryId;
  final String? businessCategoryId;
  final String? businessSubCategory;
  final String? companyType;
  final int? yearOfEstablishment;
  final String? annualRevenueRange;
  final String? numberOfEmployees;
  final String? gstNumber;
  final String? businessWebsite;

  // Professional Details
  final String? superpower;
  final List<String> iCanHelpWith;
  final List<String> iAmLookingFor;
  final List<String> businessKeywords;
  final String? productsServicesOffered;
  final String? secondaryMobile;

  // Social/Contact Visibility
  final String? linkedinProfile;
  final String? instagramHandle;
  final String? twitterHandle;
  final String? facebookProfile;
  final String? youtubeChannel;
  final String? otherWebsite;
  final String? contactVisibility;

  // Business Address
  final String? businessAddress;
  final String? businessCity;
  final String? businessState;
  final String? businessPincode;
  final String? businessCountry;
  final double? googleMapsLatitude;
  final double? googleMapsLongitude;

  // Interests/Goals
  final List<String> industriesOfInterest;
  final List<String> collaborationGoals;
  final String? preferredMeetingFormat;
  final bool willingToMentor;
  final bool openToCrossCityCollaboration;
  final bool openToSpeakingAtEvents;

  final List<String> skills;
  final List<String> interests;
  final ProfileSocialLinks? socialLinks;
  final String? profilePhotoId;
  final String? coverPhotoId;
  final String? introVideoId;
  final String? introVideoUrl;
  final String? membershipStatus;
  final String? membershipStatusLabel;
  final String? membershipPlanName;
  final String? membershipPlanId;
  final String? membershipPlanSlug;
  final DateTime? membershipStartsAt;
  final DateTime? membershipEndsAt;
  final DateTime? membershipExpiry;
  final String? medalRank;
  final String? referralCode;
  final List<CircleJoinEntity> joinedCircles;
  final List<String> awards;
  final List<String> rewards;
  final List<String> goals;
  final List<String> achievements;
  final int connectionsCount;
  final int followersCount;
  final int followingCount;
  final int meetingsDoneCount;
  final String? connectionStatus;
  final List<ProfileMediaEntity> media;
  final int coinsBalance;
  final int lifeImpactedCount;
  final int creativesCount;
  final String? category;
  final bool isBookmark;
  final bool isVerifiedPeer;
  final bool isSponsoredMember;
  final String? pincode;
  final String? storyLink;
  final String? title;
  final String? meaningAndVibe;
  final String? contributionAwardName;
  final String? contributionRecognition;
  final String? communityDirectoryListing;
  final String? introducerId;
  final String? introducerName;
  final String? introducerAvatar;
  final String? introducerDesignation;
  final String? introducerCompany;

  ProfileEntity({
    required this.id,
    this.peerId,
    this.publicProfileSlug,
    required this.fullName,
    required this.username,
    required this.bio,
    this.longBioHtml,
    required this.avatar,
    this.location,
    this.website,
    required this.posts,
    required this.connections,
    required this.badges,
    this.isOwnProfile = true,
    this.isFollowing = false,
    this.firstName,
    this.lastName,
    this.companyName,
    this.designation,
    this.businessType,
    this.about,
    this.gender,
    this.dob,
    this.anniversaryDate,
    this.experienceYears,
    this.experienceSummary,
    this.city,
    this.state,
    this.country,
    this.preferredLanguage,
    this.timezone,
    this.businessLogoId,
    this.mainBusinessCategoryId,
    this.businessCategoryId,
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
    this.businessKeywords = const [],
    this.productsServicesOffered,
    this.secondaryMobile,
    this.linkedinProfile,
    this.instagramHandle,
    this.twitterHandle,
    this.facebookProfile,
    this.youtubeChannel,
    this.otherWebsite,
    this.contactVisibility,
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
    this.skills = const [],
    this.interests = const [],
    this.socialLinks,
    this.profilePhotoId,
    this.coverPhotoId,
    this.introVideoId,
    this.introVideoUrl,
    this.membershipStatus,
    this.membershipStatusLabel,
    this.membershipPlanName,
    this.membershipPlanId,
    this.membershipPlanSlug,
    this.membershipStartsAt,
    this.membershipEndsAt,
    this.membershipExpiry,
    this.medalRank,
    this.referralCode,
    this.joinedCircles = const [],
    this.awards = const [],
    this.rewards = const [],
    this.goals = const [],
    this.achievements = const [],
    this.connectionsCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.meetingsDoneCount = 0,
    this.connectionStatus,
    this.email,
    this.phone,
    this.emailPrivacy = false,
    this.phonePrivacy = false,
    this.media = const [],
    this.coinsBalance = 0,
    this.lifeImpactedCount = 0,
    this.creativesCount = 0,
    this.category,
    this.isBookmark = false,
    this.isVerifiedPeer = false,
    this.isSponsoredMember = false,
    this.pincode,
    this.storyLink,
    this.title,
    this.meaningAndVibe,
    this.contributionAwardName,
    this.contributionRecognition,
    this.communityDirectoryListing,
    this.introducerId,
    this.introducerName,
    this.introducerAvatar,
    this.introducerDesignation,
    this.introducerCompany,
  });

  Map<String, dynamic> toUpdatePayload() {
    return {
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (companyName != null) 'company_name': companyName,
      if (designation != null) 'designation': designation,
      if (about != null) 'about': about,
      if (gender != null && gender!.isNotEmpty) 'gender': gender,
      if (dob != null) 'dob': dob!.toIso8601String().split('T').first,
      if (anniversaryDate != null) 'anniversary_date': anniversaryDate!.toIso8601String().split('T').first,
      if (experienceYears != null) 'experience_years': experienceYears,
      if (experienceSummary != null) 'experience_summary': experienceSummary,
      if (city != null && city!.isNotEmpty) 'city': city,
      if (phone != null && phone!.isNotEmpty) 'phone': phone,
      if (state != null && state!.isNotEmpty) 'state': state,
      if (country != null && country!.isNotEmpty) 'country': country,
      if (preferredLanguage != null && preferredLanguage!.isNotEmpty)
        'preferred_language': preferredLanguage,
      if (mainBusinessCategoryId != null && mainBusinessCategoryId!.isNotEmpty)
        'main_business_category_id': mainBusinessCategoryId,
      if (businessCategoryId != null && businessCategoryId!.isNotEmpty)
        'business_category_id': businessCategoryId,
      if (businessSubCategory != null && businessSubCategory!.isNotEmpty)
        'business_sub_category': businessSubCategory,
      if (businessType != null && businessType!.isNotEmpty)
        'business_type': businessType,
      if (companyType != null && companyType!.isNotEmpty)
        'company_type': companyType,
      if (yearOfEstablishment != null)
        'year_of_establishment': yearOfEstablishment,
      if (annualRevenueRange != null && annualRevenueRange!.isNotEmpty)
        'annual_revenue_range': annualRevenueRange,
      if (numberOfEmployees != null && numberOfEmployees!.isNotEmpty)
        'number_of_employees': numberOfEmployees,
      if (gstNumber != null && gstNumber!.isNotEmpty)
        'gst_number': gstNumber,
      if (businessWebsite != null && businessWebsite!.isNotEmpty)
        'business_website': businessWebsite,
      if (superpower != null && superpower!.isNotEmpty)
        'superpower': superpower,
      'i_can_help_with': iCanHelpWith,
      'i_am_looking_for': iAmLookingFor,
      'business_keywords': businessKeywords,
      if (productsServicesOffered != null)
        'products_services_offered': productsServicesOffered,
      if (secondaryMobile != null) 'secondary_mobile': secondaryMobile,
      if (linkedinProfile != null) 'linkedin_profile': linkedinProfile,
      if (instagramHandle != null) 'instagram_handle': instagramHandle,
      if (twitterHandle != null) 'twitter_handle': twitterHandle,
      if (facebookProfile != null) 'facebook_profile': facebookProfile,
      if (youtubeChannel != null) 'youtube_channel': youtubeChannel,
      if (otherWebsite != null) 'other_website': otherWebsite,
      if (contactVisibility != null) 'contact_visibility': contactVisibility,
      if (businessAddress != null) 'business_address': businessAddress,
      if (businessCity != null) 'business_city': businessCity,
      if (businessState != null) 'business_state': businessState,
      if (businessPincode != null) 'business_pincode': businessPincode,
      if (businessCountry != null) 'business_country': businessCountry,
      if (googleMapsLatitude != null)
        'google_maps_latitude': googleMapsLatitude,
      if (googleMapsLongitude != null)
        'google_maps_longitude': googleMapsLongitude,
      'industries_of_interest': industriesOfInterest,
      'collaboration_goals': collaborationGoals,
      if (preferredMeetingFormat != null)
        'preferred_meeting_format': preferredMeetingFormat,
      'willing_to_mentor': willingToMentor,
      'open_to_cross_city_collaboration': openToCrossCityCollaboration,
      'open_to_speaking_at_events': openToSpeakingAtEvents,
      'skills': skills,
      'interests': interests,
      if (profilePhotoId != null) 'profile_photo_id': profilePhotoId,
      if (coverPhotoId != null) 'cover_photo_id': coverPhotoId,
      if (introVideoId != null) 'intro_video_id': introVideoId,
    };
  }

  bool get isComplete {
    return completionPercentage >= 100;
  }

  int get completionPercentage {
    // 1. Personal completion (14 fields for Peers/Greenpreneur, 13 for Fempreneur)
    int personalCompleted = 0;
    final bool showGender = AppEnvironment.product == Product.peers ||
        AppEnvironment.product == Product.greenpreneur;
    final int personalTotal = showGender ? 14 : 13;
    if (firstName != null && firstName!.isNotEmpty) personalCompleted++;
    if (lastName != null && lastName!.isNotEmpty) personalCompleted++;
    if (companyName != null && companyName!.isNotEmpty) personalCompleted++;
    if (designation != null && designation!.isNotEmpty) personalCompleted++;
    if (about != null && about!.isNotEmpty) personalCompleted++;
    if (city != null && city!.isNotEmpty) personalCompleted++;
    if (state != null && state!.isNotEmpty) personalCompleted++;
    if (country != null && country!.isNotEmpty) personalCompleted++;
    if (phone != null && phone!.isNotEmpty) personalCompleted++;
    if (showGender && gender != null && gender!.isNotEmpty) personalCompleted++;
    if (experienceYears != null) personalCompleted++;
    if (experienceSummary != null && experienceSummary!.isNotEmpty) personalCompleted++;
    if (dob != null) personalCompleted++;
    if (introVideoId != null) personalCompleted++;
    final double personalPct = (personalCompleted / personalTotal) * 100;

    // 2. Business completion (19 fields — matches edit_profile_form.dart)
    int businessCompleted = 0;
    const int businessTotal = 19;
    if (businessType != null && businessType!.isNotEmpty) businessCompleted++;
    if (businessSubCategory != null && businessSubCategory!.isNotEmpty) businessCompleted++;
    if (companyType != null && companyType!.isNotEmpty) businessCompleted++;
    if (yearOfEstablishment != null) businessCompleted++;
    if (annualRevenueRange != null && annualRevenueRange!.isNotEmpty) businessCompleted++;
    if (numberOfEmployees != null && numberOfEmployees!.isNotEmpty) businessCompleted++;
    if (gstNumber != null && gstNumber!.isNotEmpty) businessCompleted++;
    if (businessWebsite != null && businessWebsite!.isNotEmpty) businessCompleted++;
    if (businessAddress != null && businessAddress!.isNotEmpty) businessCompleted++;
    if (businessPincode != null && businessPincode!.isNotEmpty) businessCompleted++;
    if (secondaryMobile != null && secondaryMobile!.isNotEmpty) businessCompleted++;
    if (superpower != null && superpower!.isNotEmpty) businessCompleted++;
    if (productsServicesOffered != null && productsServicesOffered!.isNotEmpty) businessCompleted++;
    if (preferredMeetingFormat != null && preferredMeetingFormat!.isNotEmpty) businessCompleted++;
    if (iCanHelpWith.isNotEmpty) businessCompleted++;
    if (iAmLookingFor.isNotEmpty) businessCompleted++;
    if (businessKeywords.isNotEmpty) businessCompleted++;
    if (industriesOfInterest.isNotEmpty) businessCompleted++;
    if (collaborationGoals.isNotEmpty) businessCompleted++;
    final double businessPct = (businessCompleted / businessTotal) * 100;

    // 3. Interests completion (2 fields — matches edit_profile_form.dart)
    int interestsCompleted = 0;
    if (skills.isNotEmpty) interestsCompleted++;
    if (interests.isNotEmpty) interestsCompleted++;
    final double interestsPct = (interestsCompleted / 2) * 100;

    // 4. Social links completion (6 fields — matches edit_profile_form.dart)
    int socialCompleted = 0;
    if (linkedinProfile != null && linkedinProfile!.isNotEmpty) socialCompleted++;
    if (facebookProfile != null && facebookProfile!.isNotEmpty) socialCompleted++;
    if (instagramHandle != null && instagramHandle!.isNotEmpty) socialCompleted++;
    if (twitterHandle != null && twitterHandle!.isNotEmpty) socialCompleted++;
    if (youtubeChannel != null && youtubeChannel!.isNotEmpty) socialCompleted++;
    if (otherWebsite != null && otherWebsite!.isNotEmpty) socialCompleted++;
    final double socialPct = (socialCompleted / 6) * 100;

    // 5. Privacy / contact visibility (matches edit_profile_form.dart)
    final double privacyPct = (contactVisibility != null && contactVisibility!.isNotEmpty) ? 100.0 : 0.0;

    return ((personalPct + businessPct + interestsPct + socialPct + privacyPct) / 5)
        .round()
        .clamp(0, 100);
  }

  ProfileEntity copyWith({
    String? id,
    String? peerId,
    String? publicProfileSlug,
    String? fullName,
    String? username,
    String? bio,
    String? longBioHtml,
    String? avatar,
    String? location,
    String? website,
    int? posts,
    int? connections,
    int? badges,
    bool? isOwnProfile,
    bool? isFollowing,
    String? firstName,
    String? lastName,
    String? companyName,
    String? designation,
    String? businessType,
    String? about,
    String? gender,
    DateTime? dob,
    DateTime? anniversaryDate,
    int? experienceYears,
    String? experienceSummary,
    String? city,
    String? state,
    String? country,
    String? preferredLanguage,
    String? timezone,
    String? businessLogoId,
    String? mainBusinessCategoryId,
    String? businessCategoryId,
    String? businessSubCategory,
    String? companyType,
    int? yearOfEstablishment,
    String? annualRevenueRange,
    String? numberOfEmployees,
    String? gstNumber,
    String? businessWebsite,
    String? superpower,
    List<String>? iCanHelpWith,
    List<String>? iAmLookingFor,
    List<String>? businessKeywords,
    String? productsServicesOffered,
    String? secondaryMobile,
    String? linkedinProfile,
    String? instagramHandle,
    String? twitterHandle,
    String? facebookProfile,
    String? youtubeChannel,
    String? otherWebsite,
    String? contactVisibility,
    String? businessAddress,
    String? businessCity,
    String? businessState,
    String? businessPincode,
    String? businessCountry,
    double? googleMapsLatitude,
    double? googleMapsLongitude,
    List<String>? industriesOfInterest,
    List<String>? collaborationGoals,
    String? preferredMeetingFormat,
    bool? willingToMentor,
    bool? openToCrossCityCollaboration,
    bool? openToSpeakingAtEvents,
    List<String>? skills,
    List<String>? interests,
    ProfileSocialLinks? socialLinks,
    String? profilePhotoId,
    String? coverPhotoId,
    String? membershipStatus,
    String? membershipStatusLabel,
    String? membershipPlanName,
    String? membershipPlanId,
    String? membershipPlanSlug,
    DateTime? membershipStartsAt,
    DateTime? membershipEndsAt,
    DateTime? membershipExpiry,
    String? medalRank,
    String? referralCode,
    List<CircleJoinEntity>? joinedCircles,
    List<String>? awards,
    List<String>? rewards,
    List<String>? goals,
    List<String>? achievements,
    int? connectionsCount,
    int? followersCount,
    int? followingCount,
    int? meetingsDoneCount,
    String? connectionStatus,
    String? email,
    String? phone,
    bool? emailPrivacy,
    bool? phonePrivacy,
    List<ProfileMediaEntity>? media,
    int? coinsBalance,
    int? lifeImpactedCount,
    int? creativesCount,
    String? category,
    bool? isBookmark,
    bool? isVerifiedPeer,
    bool? isSponsoredMember,
    String? pincode,
    String? storyLink,
    String? title,
    String? meaningAndVibe,
    String? contributionAwardName,
    String? contributionRecognition,
    String? communityDirectoryListing,
    String? introVideoId,
    String? introVideoUrl,
  }) {
    return ProfileEntity(
      id: id ?? this.id,
      peerId: peerId ?? this.peerId,
      publicProfileSlug: publicProfileSlug ?? this.publicProfileSlug,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      longBioHtml: longBioHtml ?? this.longBioHtml,
      avatar: avatar ?? this.avatar,
      location: location ?? this.location,
      website: website ?? this.website,
      posts: posts ?? this.posts,
      connections: connections ?? this.connections,
      badges: badges ?? this.badges,
      isOwnProfile: isOwnProfile ?? this.isOwnProfile,
      isFollowing: isFollowing ?? this.isFollowing,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      companyName: companyName ?? this.companyName,
      designation: designation ?? this.designation,
      businessType: businessType ?? this.businessType,
      about: about ?? this.about,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      anniversaryDate: anniversaryDate ?? this.anniversaryDate,
      experienceYears: experienceYears ?? this.experienceYears,
      experienceSummary: experienceSummary ?? this.experienceSummary,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      timezone: timezone ?? this.timezone,
      businessLogoId: businessLogoId ?? this.businessLogoId,
      mainBusinessCategoryId:
          mainBusinessCategoryId ?? this.mainBusinessCategoryId,
      businessCategoryId: businessCategoryId ?? this.businessCategoryId,
      businessSubCategory: businessSubCategory ?? this.businessSubCategory,
      companyType: companyType ?? this.companyType,
      yearOfEstablishment: yearOfEstablishment ?? this.yearOfEstablishment,
      annualRevenueRange: annualRevenueRange ?? this.annualRevenueRange,
      numberOfEmployees: numberOfEmployees ?? this.numberOfEmployees,
      gstNumber: gstNumber ?? this.gstNumber,
      businessWebsite: businessWebsite ?? this.businessWebsite,
      superpower: superpower ?? this.superpower,
      iCanHelpWith: iCanHelpWith ?? this.iCanHelpWith,
      iAmLookingFor: iAmLookingFor ?? this.iAmLookingFor,
      businessKeywords: businessKeywords ?? this.businessKeywords,
      productsServicesOffered:
          productsServicesOffered ?? this.productsServicesOffered,
      secondaryMobile: secondaryMobile ?? this.secondaryMobile,
      linkedinProfile: linkedinProfile ?? this.linkedinProfile,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      twitterHandle: twitterHandle ?? this.twitterHandle,
      facebookProfile: facebookProfile ?? this.facebookProfile,
      youtubeChannel: youtubeChannel ?? this.youtubeChannel,
      otherWebsite: otherWebsite ?? this.otherWebsite,
      contactVisibility: contactVisibility ?? this.contactVisibility,
      businessAddress: businessAddress ?? this.businessAddress,
      businessCity: businessCity ?? this.businessCity,
      businessState: businessState ?? this.businessState,
      businessPincode: businessPincode ?? this.businessPincode,
      businessCountry: businessCountry ?? this.businessCountry,
      googleMapsLatitude: googleMapsLatitude ?? this.googleMapsLatitude,
      googleMapsLongitude: googleMapsLongitude ?? this.googleMapsLongitude,
      industriesOfInterest: industriesOfInterest ?? this.industriesOfInterest,
      collaborationGoals: collaborationGoals ?? this.collaborationGoals,
      preferredMeetingFormat:
          preferredMeetingFormat ?? this.preferredMeetingFormat,
      willingToMentor: willingToMentor ?? this.willingToMentor,
      openToCrossCityCollaboration:
          openToCrossCityCollaboration ?? this.openToCrossCityCollaboration,
      openToSpeakingAtEvents:
          openToSpeakingAtEvents ?? this.openToSpeakingAtEvents,
      skills: skills ?? this.skills,
      interests: interests ?? this.interests,
      socialLinks: socialLinks ?? this.socialLinks,
      profilePhotoId: profilePhotoId ?? this.profilePhotoId,
      coverPhotoId: coverPhotoId ?? this.coverPhotoId,
      introVideoId: introVideoId ?? this.introVideoId,
      introVideoUrl: introVideoUrl ?? this.introVideoUrl,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      membershipStatusLabel: membershipStatusLabel ?? this.membershipStatusLabel,
      membershipPlanName: membershipPlanName ?? this.membershipPlanName,
      membershipPlanId: membershipPlanId ?? this.membershipPlanId,
      membershipPlanSlug: membershipPlanSlug ?? this.membershipPlanSlug,
      membershipStartsAt: membershipStartsAt ?? this.membershipStartsAt,
      membershipEndsAt: membershipEndsAt ?? this.membershipEndsAt,
      membershipExpiry: membershipExpiry ?? this.membershipExpiry,
      medalRank: medalRank ?? this.medalRank,
      referralCode: referralCode ?? this.referralCode,
      joinedCircles: joinedCircles ?? this.joinedCircles,
      awards: awards ?? this.awards,
      rewards: rewards ?? this.rewards,
      goals: goals ?? this.goals,
      achievements: achievements ?? this.achievements,
      connectionsCount: connectionsCount ?? this.connectionsCount,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      meetingsDoneCount: meetingsDoneCount ?? this.meetingsDoneCount,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      emailPrivacy: emailPrivacy ?? this.emailPrivacy,
      phonePrivacy: phonePrivacy ?? this.phonePrivacy,
      media: media ?? this.media,
      coinsBalance: coinsBalance ?? this.coinsBalance,
      lifeImpactedCount: lifeImpactedCount ?? this.lifeImpactedCount,
      creativesCount: creativesCount ?? this.creativesCount,
      category: category ?? this.category,
      isBookmark: isBookmark ?? this.isBookmark,
      isVerifiedPeer: isVerifiedPeer ?? this.isVerifiedPeer,
      isSponsoredMember: isSponsoredMember ?? this.isSponsoredMember,
      pincode: pincode ?? this.pincode,
      storyLink: storyLink ?? this.storyLink,
      title: title ?? this.title,
      meaningAndVibe: meaningAndVibe ?? this.meaningAndVibe,
      contributionAwardName: contributionAwardName ?? this.contributionAwardName,
      contributionRecognition: contributionRecognition ?? this.contributionRecognition,
      communityDirectoryListing: communityDirectoryListing ?? this.communityDirectoryListing,
    );
  }
}

class ProfileMediaEntity extends Equatable {
  final String id;
  final String url;
  final String type;

  const ProfileMediaEntity({
    required this.id,
    required this.url,
    required this.type,
  });

  Map<String, dynamic> toJson() => {'id': id, 'url': url, 'type': type};

  factory ProfileMediaEntity.fromJson(Map<String, dynamic> json) {
    return ProfileMediaEntity(
      id: json['id']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      type: json['type']?.toString() ?? 'video',
    );
  }

  @override
  List<Object?> get props => [id, url, type];
}

class CircleJoinEntity {
  final String id;
  final String name;
  final String? logoUrl;
  final DateTime joinedAt;
  final DateTime? endsAt;

  CircleJoinEntity({
    required this.id,
    required this.name,
    this.logoUrl,
    required this.joinedAt,
    this.endsAt,
  });
}

class ProfileSocialLinks {
  final String? linkedin;
  final String? facebook;
  final String? instagram;
  final String? website;

  ProfileSocialLinks({
    this.linkedin,
    this.facebook,
    this.instagram,
    this.website,
  });

  ProfileSocialLinks copyWith({
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
  }) {
    return ProfileSocialLinks(
      linkedin: linkedin ?? this.linkedin,
      facebook: facebook ?? this.facebook,
      instagram: instagram ?? this.instagram,
      website: website ?? this.website,
    );
  }
}

class ProfileBadgeEntity {
  final String id;
  final String title;
  final String description;
  final String icon;
  final Color color;
  final bool isUnlocked;
  final DateTime? unlockedDate;

  ProfileBadgeEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.isUnlocked,
    this.unlockedDate,
  });
}

class ProfileSocialLinkEntity {
  final String id;
  final String platform;
  final String username;
  final String icon;

  ProfileSocialLinkEntity({
    required this.id,
    required this.platform,
    required this.username,
    required this.icon,
  });
}
