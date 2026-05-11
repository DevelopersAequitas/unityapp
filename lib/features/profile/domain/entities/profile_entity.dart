import 'package:flutter/material.dart';

class ProfileEntity {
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
  final bool isFollowing;
  final String? email;
  final String? phone;
  final bool emailPrivacy;
  final bool phonePrivacy;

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
  final ProfileSocialLinks? socialLinks;
  final String? profilePhotoId;
  final String? coverPhotoId;
  final String? membershipStatus;
  final DateTime? membershipStartsAt;
  final DateTime? membershipEndsAt;
  final String? medalRank;
  final String? referralCode;
  final List<CircleJoinEntity> joinedCircles;
  final List<String> awards;
  final List<String> rewards;
  final List<String> goals;
  final List<String> achievements;
  final List<String> businessKeywords;
  final int connectionsCount;
  final int followersCount;
  final int meetingsDoneCount;
  final String? connectionStatus;

  ProfileEntity({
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
    this.isFollowing = false,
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
    this.joinedCircles = const [],
    this.awards = const [],
    this.rewards = const [],
    this.goals = const [],
    this.achievements = const [],
    this.businessKeywords = const [],
    this.connectionsCount = 0,
    this.followersCount = 0,
    this.meetingsDoneCount = 0,
    this.connectionStatus,
    this.email,
    this.phone,
    this.emailPrivacy = false,
    this.phonePrivacy = false,
  });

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

  int get completionPercentage {
    int completed = 0;
    int total = 10;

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

  ProfileEntity copyWith({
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
    bool? isFollowing,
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
    ProfileSocialLinks? socialLinks,
    String? profilePhotoId,
    String? coverPhotoId,
    String? membershipStatus,
    DateTime? membershipStartsAt,
    DateTime? membershipEndsAt,
    String? medalRank,
    String? referralCode,
    List<CircleJoinEntity>? joinedCircles,
    List<String>? awards,
    List<String>? rewards,
    List<String>? goals,
    List<String>? achievements,
    List<String>? businessKeywords,
    int? connectionsCount,
    int? followersCount,
    int? meetingsDoneCount,
    String? connectionStatus,
    String? email,
    String? phone,
    bool? emailPrivacy,
    bool? phonePrivacy,
  }) {
    return ProfileEntity(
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
      isFollowing: isFollowing ?? this.isFollowing,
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
      joinedCircles: joinedCircles ?? this.joinedCircles,
      awards: awards ?? this.awards,
      rewards: rewards ?? this.rewards,
      goals: goals ?? this.goals,
      achievements: achievements ?? this.achievements,
      businessKeywords: businessKeywords ?? this.businessKeywords,
      connectionsCount: connectionsCount ?? this.connectionsCount,
      followersCount: followersCount ?? this.followersCount,
      meetingsDoneCount: meetingsDoneCount ?? this.meetingsDoneCount,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      emailPrivacy: emailPrivacy ?? this.emailPrivacy,
      phonePrivacy: phonePrivacy ?? this.phonePrivacy,
    );
  }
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
