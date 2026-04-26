import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/utils/string_utils.dart';

class CityModel {
  final String? id;
  final String name;

  CityModel({
    this.id,
    required this.name,
  });

  factory CityModel.fromJson(Map<String, dynamic> json) {
    return CityModel(
      id: json['id']?.toString(),
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}

class MemberListItem {
  final String id;
  final String displayName;
  final String? companyName;
  final String? city;
  final String? profilePhotoUrl;
  final String? medalRank;

  MemberListItem({
    required this.id,
    required this.displayName,
    this.companyName,
    this.city,
    this.profilePhotoUrl,
    this.medalRank,
  });

  factory MemberListItem.fromJson(Map<String, dynamic> json) {
    String? cityName;
    if (json['city'] != null) {
      if (json['city'] is Map) {
        cityName = json['city']['name']?.toString();
      } else {
        cityName = json['city']?.toString();
      }
    }

    // Handle display_name with fallback to first_name + last_name
    String displayName = json['display_name']?.toString() ?? '';
    if (displayName.isEmpty) {
      final firstName = json['first_name']?.toString() ?? '';
      final lastName = json['last_name']?.toString() ?? '';
      displayName = '$firstName $lastName'.trim();
    }
    
    // If still empty, use a default
    if (displayName.isEmpty) {
      displayName = 'Unknown User';
    }

    // Ensure consistent capitalization for display name, company and city
    displayName = StringUtils.capitalizeEachWord(displayName);
    final companyName = StringUtils.capitalizeEachWord(
      json['company_name']?.toString() ?? json['company']?.toString(),
    );
    final formattedCityName = StringUtils.capitalizeEachWord(cityName);

    // Handle profile photo URL - check multiple possible field names
    String? profilePhotoUrl = json['profile_photo_url']?.toString() ?? 
                             json['profile_photo']?.toString() ??
                             json['avatar']?.toString() ??
                             json['photo_url']?.toString();

    return MemberListItem(
      id: json['id']?.toString() ?? '',
      displayName: displayName,
      companyName: companyName,
      city: formattedCityName,
      profilePhotoUrl: profilePhotoUrl,
      medalRank: json['medal_rank']?.toString() ?? 
                 json['rank']?.toString() ?? 
                 json['medalRank']?.toString(),
    );
  }
}

class MemberDetail {
  final String id;
  final String publicProfileSlug;
  final String firstName;
  final String lastName;
  final String displayName;
  final String? companyName;
  final String? designation;
  final String? email;
  final String? phone;
  final CityModel? city;
  final String? bio;
  final String membershipStatus;
  final DateTime? membershipStartsAt;
  final DateTime? membershipEndsAt;
  final DateTime? circleJoinedAt;
  final DateTime? circleExpiresAt;
  final int coinsBalance;
  final String? profilePhotoUrl;
  final String? coverPhotoUrl;
  final String? businessType;
  final SocialLinks? socialLinks;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? medalRank;

  MemberDetail({
    required this.id,
    required this.publicProfileSlug,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    this.companyName,
    this.designation,
    this.email,
    this.phone,
    this.city,
    this.bio,
    required this.membershipStatus,
    this.membershipStartsAt,
    this.membershipEndsAt,
    this.circleJoinedAt,
    this.circleExpiresAt,
    required this.coinsBalance,
    this.profilePhotoUrl,
    this.coverPhotoUrl,
    this.businessType,
    this.socialLinks,
    this.lastLoginAt,
    required this.createdAt,
    required this.updatedAt,
    this.medalRank,
  });

  factory MemberDetail.fromJson(Map<String, dynamic> json) {
    return MemberDetail(
      id: json['id']?.toString() ?? '',
      publicProfileSlug: json['public_profile_slug']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      companyName: json['company_name']?.toString(),
      designation: json['designation']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      city: json['city'] != null
          ? (json['city'] is Map
              ? CityModel.fromJson(json['city'] as Map<String, dynamic>)
              : null)
          : null,
      bio: json['bio']?.toString(),
      membershipStatus: json['membership_status']?.toString() ?? 'visitor',
      membershipStartsAt: membershipDateFromProfileMap(json, isEnd: false),
      membershipEndsAt: membershipDateFromProfileMap(json, isEnd: true),
      circleJoinedAt: parseApiDateTime(json['circle_joined_at']),
      circleExpiresAt: parseApiDateTime(json['circle_expires_at']),
      coinsBalance: json['coins_balance'] as int? ?? 0,
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      coverPhotoUrl: json['cover_photo_url']?.toString(),
      businessType: json['business_type']?.toString(),
      socialLinks: json['social_links'] != null
          ? SocialLinks.fromJson(json['social_links'] as Map<String, dynamic>)
          : null,
      lastLoginAt: parseApiDateTime(json['last_login_at']),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'].toString())
          : DateTime.now(),
      medalRank: json['medal_rank']?.toString() ?? 
                 json['rank']?.toString() ?? 
                 json['medalRank']?.toString(),
    );
  }
}

class SocialLinks {
  final String? facebook;
  final String? instagram;
  final String? linkedin;
  final String? twitter;
  final String? youtube;
  final String? website;

  SocialLinks({
    this.facebook,
    this.instagram,
    this.linkedin,
    this.twitter,
    this.youtube,
    this.website,
  });

  factory SocialLinks.fromJson(Map<String, dynamic> json) {
    return SocialLinks(
      facebook: json['facebook']?.toString(),
      instagram: json['instagram']?.toString(),
      linkedin: json['linkedin']?.toString(),
      twitter: json['twitter']?.toString(),
      youtube: json['youtube']?.toString(),
      website: json['website']?.toString(),
    );
  }
}

