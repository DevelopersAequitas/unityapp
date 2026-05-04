import 'package:flutter/material.dart';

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
  final String? about;
  final String? gender;
  final DateTime? dob;
  final int? experienceYears;
  final String? experienceSummary;
  final String? cityId;
  final List<String> skills;
  final List<String> interests;
  final SocialLinks? socialLinks;
  final String? profilePhotoId;
  final String? coverPhotoId;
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
    this.about,
    this.gender,
    this.dob,
    this.experienceYears,
    this.experienceSummary,
    this.cityId,
    this.skills = const [],
    this.interests = const [],
    this.socialLinks,
    this.profilePhotoId,
    this.coverPhotoId,
    this.membershipStatus,
    this.membershipStartsAt,
    this.membershipEndsAt,
    this.medalRank,
    this.referralCode,
  });

  // Check if profile is complete
  bool get isComplete {
    return firstName != null &&
        lastName != null &&
        companyName != null &&
        designation != null &&
        about != null &&
        about!.isNotEmpty &&
        gender != null &&
        dob != null &&
        experienceYears != null &&
        experienceSummary != null &&
        experienceSummary!.isNotEmpty &&
        skills.isNotEmpty &&
        interests.isNotEmpty;
  }

  // Calculate profile completion percentage
  int get completionPercentage {
    int completed = 0;
    int total = 10; // Total fields to check
    
    if (firstName != null && firstName!.isNotEmpty) completed++;
    if (lastName != null && lastName!.isNotEmpty) completed++;
    if (companyName != null && companyName!.isNotEmpty) completed++;
    if (designation != null && designation!.isNotEmpty) completed++;
    if (about != null && about!.isNotEmpty) completed++;
    if (gender != null) completed++;
    if (dob != null) completed++;
    if (experienceYears != null) completed++;
    if (experienceSummary != null && experienceSummary!.isNotEmpty) completed++;
    if (skills.isNotEmpty || interests.isNotEmpty) completed++;
    
    return ((completed / total) * 100).round();
  }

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
    String? about,
    String? gender,
    DateTime? dob,
    int? experienceYears,
    String? experienceSummary,
    String? cityId,
    List<String>? skills,
    List<String>? interests,
    SocialLinks? socialLinks,
    String? profilePhotoId,
    String? coverPhotoId,
    String? membershipStatus,
    DateTime? membershipStartsAt,
    DateTime? membershipEndsAt,
    String? medalRank,
    String? referralCode,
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
      about: about ?? this.about,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      experienceYears: experienceYears ?? this.experienceYears,
      experienceSummary: experienceSummary ?? this.experienceSummary,
      cityId: cityId ?? this.cityId,
      skills: skills ?? this.skills,
      interests: interests ?? this.interests,
      socialLinks: socialLinks ?? this.socialLinks,
      profilePhotoId: profilePhotoId ?? this.profilePhotoId,
      coverPhotoId: coverPhotoId ?? this.coverPhotoId,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      membershipStartsAt: membershipStartsAt ?? this.membershipStartsAt,
      membershipEndsAt: membershipEndsAt ?? this.membershipEndsAt,
      medalRank: medalRank ?? this.medalRank,
      referralCode: referralCode ?? this.referralCode,
    );
  }
}

class SocialLinks {
  final String? linkedin;
  final String? facebook;
  final String? instagram;
  final String? website;

  SocialLinks({
    this.linkedin,
    this.facebook,
    this.instagram,
    this.website,
  });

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
