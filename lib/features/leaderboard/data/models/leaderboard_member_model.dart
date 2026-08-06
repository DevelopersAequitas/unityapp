import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/utils/media_url_utils.dart';

class LeaderboardMemberModel extends LeaderboardMember {
  LeaderboardMemberModel({
    required super.rank,
    required super.id,
    required super.displayName,
    super.firstName,
    super.lastName,
    super.companyName,
    super.category,
    super.profilePhotoUrl,
    required super.coinsBalance,
    required super.lifeImpactedCount,
    super.coinMedalRank,
    super.coinMilestoneTitle,
    super.coinMilestoneMeaning,
    super.cityName,
  });

  factory LeaderboardMemberModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['user'] is Map ? Map<String, dynamic>.from(json['user'] as Map) : null);

    final String id = (json['id'] ??
            json['userId'] ??
            json['user_id'] ??
            json['member_id'] ??
            userMap?['id'] ??
            userMap?['userId'] ??
            userMap?['user_id'] ??
            '')
        .toString();

    final String firstName = (json['first_name'] ??
            json['firstName'] ??
            userMap?['first_name'] ??
            userMap?['firstName'] ??
            '')
        .toString();

    final String lastName = (json['last_name'] ??
            json['lastName'] ??
            userMap?['last_name'] ??
            userMap?['lastName'] ??
            '')
        .toString();

    String displayName = (json['display_name'] ??
            json['displayName'] ??
            json['name'] ??
            json['full_name'] ??
            userMap?['display_name'] ??
            userMap?['displayName'] ??
            userMap?['name'] ??
            userMap?['full_name'] ??
            '')
        .toString();

    if (displayName.trim().isEmpty) {
      displayName = '$firstName $lastName'.trim();
    }
    if (displayName.trim().isEmpty) {
      displayName = 'Unity Member';
    }

    final String? companyName = json['company_name']?.toString() ??
        json['company']?.toString() ??
        json['business_name']?.toString() ??
        userMap?['company_name']?.toString() ??
        userMap?['company']?.toString() ??
        userMap?['business_name']?.toString();

    String? category;
    final rawCat = json['level4_category'] ??
        json['level_4_category'] ??
        json['level4Category'] ??
        json['category'] ??
        json['business_sub_category'] ??
        userMap?['level4_category'] ??
        userMap?['level_4_category'] ??
        userMap?['level4Category'] ??
        userMap?['category'] ??
        userMap?['business_sub_category'];
    if (rawCat != null) {
      if (rawCat is Map) {
        category = rawCat['name']?.toString();
      } else {
        final str = rawCat.toString().trim();
        if (str.contains('>')) {
          final parts = str.split('>').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          category = parts.length >= 4 ? parts[3] : parts.last;
        } else {
          category = str.isNotEmpty ? str : null;
        }
      }
    }

    String? rawPhoto;
    if (json['profile_photo'] is Map) {
      rawPhoto = (json['profile_photo'] as Map)['url']?.toString();
    } else if (json['profile_photo'] != null) {
      rawPhoto = json['profile_photo'].toString();
    }
    rawPhoto ??= json['profile_photo_url']?.toString() ??
        json['profile_photo_image']?.toString() ??
        json['avatar_url']?.toString() ??
        json['avatar']?.toString() ??
        json['photo_url']?.toString() ??
        json['image']?.toString();

    if (rawPhoto == null && userMap != null) {
      if (userMap['profile_photo'] is Map) {
        rawPhoto = (userMap['profile_photo'] as Map)['url']?.toString();
      } else if (userMap['profile_photo'] != null) {
        rawPhoto = userMap['profile_photo'].toString();
      }
      rawPhoto ??= userMap['profile_photo_url']?.toString() ??
          userMap['profile_photo_image']?.toString() ??
          userMap['avatar_url']?.toString() ??
          userMap['avatar']?.toString() ??
          userMap['photo_url']?.toString() ??
          userMap['image']?.toString();
    }

    final String? profilePhotoUrl = MediaUrlUtils.resolveMediaUrl(rawPhoto);

    final int rank = int.tryParse(json['rank']?.toString() ?? '0') ?? 0;
    final int coinsBalance = int.tryParse((json['coins_balance'] ?? json['coins'] ?? json['total_coins'] ?? userMap?['coins_balance'])?.toString() ?? '0') ?? 0;
    final int lifeImpactedCount = int.tryParse((json['life_impacted_count'] ?? json['total_life_impact'] ?? userMap?['life_impacted_count'])?.toString() ?? '0') ?? 0;

    String? cityName;
    final cityObj = json['city'] ?? userMap?['city'];
    if (cityObj is Map) {
      cityName = cityObj['name']?.toString();
    } else {
      cityName = cityObj?.toString() ?? json['city_name']?.toString() ?? userMap?['city_name']?.toString();
    }

    return LeaderboardMemberModel(
      rank: rank,
      id: id,
      displayName: displayName,
      firstName: firstName.isNotEmpty ? firstName : null,
      lastName: lastName.isNotEmpty ? lastName : null,
      companyName: companyName,
      category: category,
      profilePhotoUrl: profilePhotoUrl != null && profilePhotoUrl.isNotEmpty ? profilePhotoUrl : null,
      coinsBalance: coinsBalance,
      lifeImpactedCount: lifeImpactedCount,
      coinMedalRank: json['coin_medal_rank']?.toString() ?? userMap?['medal_rank']?.toString(),
      coinMilestoneTitle: json['coin_milestone_title']?.toString(),
      coinMilestoneMeaning: json['coin_milestone_meaning']?.toString(),
      cityName: cityName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rank': rank,
      'id': id,
      'display_name': displayName,
      'first_name': firstName,
      'last_name': lastName,
      'company_name': companyName,
      'category': category,
      'profile_photo_url': profilePhotoUrl,
      'coins_balance': coinsBalance,
      'life_impacted_count': lifeImpactedCount,
      'coin_medal_rank': coinMedalRank,
      'coin_milestone_title': coinMilestoneTitle,
      'coin_milestone_meaning': coinMilestoneMeaning,
      'city_name': cityName,
    };
  }
}
