import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';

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
    return LeaderboardMemberModel(
      rank: json['rank'] ?? 0,
      id: json['id'] ?? '',
      displayName: json['display_name'] ?? '',
      firstName: json['first_name'],
      lastName: json['last_name'],
      companyName: json['company_name'],
      category: json['category'],
      profilePhotoUrl: json['profile_photo']?['url'],
      coinsBalance: json['coins_balance'] ?? 0,
      lifeImpactedCount: json['life_impacted_count'] ?? 0,
      coinMedalRank: json['coin_medal_rank'],
      coinMilestoneTitle: json['coin_milestone_title'],
      coinMilestoneMeaning: json['coin_milestone_meaning'],
      cityName: json['city']?['name']?.toString() ?? json['city_name']?.toString(),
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
      'profile_photo': {
        'url': profilePhotoUrl,
      },
      'coins_balance': coinsBalance,
      'life_impacted_count': lifeImpactedCount,
      'coin_medal_rank': coinMedalRank,
      'coin_milestone_title': coinMilestoneTitle,
      'coin_milestone_meaning': coinMilestoneMeaning,
      'city_name': cityName,
    };
  }
}
