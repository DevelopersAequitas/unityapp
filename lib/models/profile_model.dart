import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';

class UserProfile {
  final String id;
  final String fullName;
  final String username;
  final String bio;
  final String avatar;
  final String? location;
  final String? website;
  final int posts;
  final int connections;
  final int badges;
  final bool isOwnProfile;

  // New professional fields
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? designation;
  final String? businessType;
  final String? about;
  final String? gender;
  final DateTime? dob;
  final int? experienceYears;
  final String? experienceSummary;
  final String? city;
  final String? state;
  final String? country;
  final String? preferredLanguage;
  final String? timezone;

  // Business details
  final String? businessLogoId;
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
  final SocialLinks? socialLinks;
  final String? profilePhotoId;
  final String? coverPhotoId;
  final String? introVideoId;
  final String? introVideoUrl;
  final List<ProfileMediaEntity> media;
  final int coinsBalance;
  final int lifeImpactedCount;

  /// From API `membership_status` (e.g. `free_peer`, `member`).
  final String? membershipStatus;

  /// From API `membership_starts_at` (ISO-8601).
  final DateTime? membershipStartsAt;

  /// From API `membership_ends_at` (ISO-8601).
  final DateTime? membershipEndsAt;

  /// From API `medal_rank`.
  final String? medalRank;

  /// From API `referral_code`.
  final String? referralCode;
  final bool isVerifiedPeer;

  UserProfile({
    required this.id,
    required this.fullName,
    required this.username,
    required this.bio,
    required this.avatar,
    this.location,
    this.website,
    required this.posts,
    required this.connections,
    required this.badges,
    this.isOwnProfile = true,
    this.firstName,
    this.lastName,
    this.companyName,
    this.designation,
    this.businessType,
    this.about,
    this.gender,
    this.dob,
    this.experienceYears,
    this.experienceSummary,
    this.city,
    this.state,
    this.country,
    this.preferredLanguage,
    this.timezone,
    this.businessLogoId,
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
    this.membershipStartsAt,
    this.membershipEndsAt,
    this.medalRank,
    this.referralCode,
    this.media = const [],
    this.coinsBalance = 0,
    this.lifeImpactedCount = 0,
    this.isVerifiedPeer = false,
  });

  // Check if profile is complete
  // bool get isComplete {
  //   return completionPercentage >= 100;
  // }

  // Calculate profile completion percentage
  int get completionPercentage {
    // 1. Personal completion
    int personalCompleted = 0;
    const int personalTotal = 9;
    if (firstName != null && firstName!.isNotEmpty) personalCompleted++;
    if (lastName != null && lastName!.isNotEmpty) personalCompleted++;
    if (companyName != null && companyName!.isNotEmpty) personalCompleted++;
    if (designation != null && designation!.isNotEmpty) personalCompleted++;
    if (about != null && about!.isNotEmpty) personalCompleted++;
    if (gender != null) personalCompleted++;
    if (dob != null) personalCompleted++;
    if (experienceYears != null) personalCompleted++;
    if (experienceSummary != null && experienceSummary!.isNotEmpty) {
      personalCompleted++;
    }
    final double personalPct = (personalCompleted / personalTotal) * 100;

    // 2. Business completion
    int businessCompleted = 0;
    const int businessTotal = 5;
    if (businessType != null && businessType!.isNotEmpty) businessCompleted++;
    if (yearOfEstablishment != null) businessCompleted++;
    if (annualRevenueRange != null && annualRevenueRange!.isNotEmpty) {
      businessCompleted++;
    }
    if (superpower != null && superpower!.isNotEmpty) businessCompleted++;
    if (productsServicesOffered != null && productsServicesOffered!.isNotEmpty) {
      businessCompleted++;
    }
    final double businessPct = (businessCompleted / businessTotal) * 100;

    // 3. Interests completion
    final double interestsPct = (skills.isNotEmpty || interests.isNotEmpty)
        ? 100.0
        : 0.0;

    // 4. Privacy completion
    final double privacyPct = (contactVisibility != null) ? 100.0 : 0.0;

    return ((personalPct + businessPct + interestsPct + privacyPct) / 4)
        .round()
        .clamp(0, 100);
  }

  String? get phone => null;

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? username,
    String? bio,
    String? avatar,
    String? location,
    String? website,
    int? posts,
    int? connections,
    int? badges,
    bool? isOwnProfile,
    String? firstName,
    String? lastName,
    String? companyName,
    String? designation,
    String? businessType,
    String? about,
    String? gender,
    DateTime? dob,
    int? experienceYears,
    String? experienceSummary,
    String? city,
    String? state,
    String? country,
    String? preferredLanguage,
    String? businessLogoId,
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
    SocialLinks? socialLinks,
    String? profilePhotoId,
    String? coverPhotoId,
    String? introVideoId,
    String? introVideoUrl,
    String? membershipStatus,
    DateTime? membershipStartsAt,
    DateTime? membershipEndsAt,
    String? medalRank,
    String? referralCode,
    List<ProfileMediaEntity>? media,
    int? coinsBalance,
    int? lifeImpactedCount,
    bool? isVerifiedPeer,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      avatar: avatar ?? this.avatar,
      location: location ?? this.location,
      website: website ?? this.website,
      posts: posts ?? this.posts,
      connections: connections ?? this.connections,
      badges: badges ?? this.badges,
      isOwnProfile: isOwnProfile ?? this.isOwnProfile,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      companyName: companyName ?? this.companyName,
      designation: designation ?? this.designation,
      businessType: businessType ?? this.businessType,
      about: about ?? this.about,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      experienceYears: experienceYears ?? this.experienceYears,
      experienceSummary: experienceSummary ?? this.experienceSummary,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      businessLogoId: businessLogoId ?? this.businessLogoId,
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
      membershipStartsAt: membershipStartsAt ?? this.membershipStartsAt,
      membershipEndsAt: membershipEndsAt ?? this.membershipEndsAt,
      medalRank: medalRank ?? this.medalRank,
      referralCode: referralCode ?? this.referralCode,
      media: media ?? this.media,
      coinsBalance: coinsBalance ?? this.coinsBalance,
      lifeImpactedCount: lifeImpactedCount ?? this.lifeImpactedCount,
      isVerifiedPeer: isVerifiedPeer ?? this.isVerifiedPeer,
    );
  }
}

class SocialLinks {
  final String? linkedin;
  final String? facebook;
  final String? instagram;
  final String? website;

  SocialLinks({this.linkedin, this.facebook, this.instagram, this.website});

  SocialLinks copyWith({
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
  }) {
    return SocialLinks(
      linkedin: linkedin ?? this.linkedin,
      facebook: facebook ?? this.facebook,
      instagram: instagram ?? this.instagram,
      website: website ?? this.website,
    );
  }
}

class BadgeModel {
  final String id;
  final String title;
  final String description;
  final String icon;
  final Color color;
  final bool isUnlocked;
  final DateTime? unlockedDate;

  BadgeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.isUnlocked,
    this.unlockedDate,
  });
}

class SocialLink {
  final String id;
  final String platform;
  final String username;
  final String icon;

  SocialLink({
    required this.id,
    required this.platform,
    required this.username,
    required this.icon,
  });
}
