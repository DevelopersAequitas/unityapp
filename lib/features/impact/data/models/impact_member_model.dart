import 'package:unity/features/impact/domain/entities/impact_member.dart';

class ImpactMemberModel extends ImpactMember {
  ImpactMemberModel({
    required super.rank,
    required super.id,
    required super.displayName,
    super.companyName,
    super.category,
    super.profilePhotoUrl,
    required super.lifeImpactedCount,
    required super.coinsBalance,
    super.coinMedalRank,
    super.cityName,
  });

  factory ImpactMemberModel.fromJson(Map<String, dynamic> json) {
    return ImpactMemberModel(
      rank: json['rank'] ?? 0,
      id: json['id'] ?? '',
      displayName: json['display_name'] ?? 'Anonymous',
      companyName: json['company_name'],
      category: json['category'],
      profilePhotoUrl: json['profile_photo']?['url'],
      lifeImpactedCount: json['life_impacted_count'] ?? 0,
      coinsBalance: json['coins_balance'] ?? 0,
      coinMedalRank: json['coin_medal_rank'],
      cityName: json['city']?['name']?.toString() ?? json['city_name']?.toString(),
    );
  }
}
