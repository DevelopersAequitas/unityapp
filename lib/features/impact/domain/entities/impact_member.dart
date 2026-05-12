class ImpactMember {
  final int rank;
  final String id;
  final String displayName;
  final String? companyName;
  final String? category;
  final String? profilePhotoUrl;
  final int lifeImpactedCount;
  final int coinsBalance;
  final String? coinMedalRank;
  final String? cityName;

  ImpactMember({
    required this.rank,
    required this.id,
    required this.displayName,
    this.companyName,
    this.category,
    this.profilePhotoUrl,
    required this.lifeImpactedCount,
    required this.coinsBalance,
    this.coinMedalRank,
    this.cityName,
  });
}
