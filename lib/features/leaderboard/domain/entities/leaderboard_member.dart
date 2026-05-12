class LeaderboardMember {
  final int rank;
  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? category;
  final String? profilePhotoUrl;
  final int coinsBalance;
  final int lifeImpactedCount;
  final String? coinMedalRank;
  final String? coinMilestoneTitle;
  final String? coinMilestoneMeaning;
  final String? cityName;

  LeaderboardMember({
    required this.rank,
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.companyName,
    this.category,
    this.profilePhotoUrl,
    required this.coinsBalance,
    required this.lifeImpactedCount,
    this.coinMedalRank,
    this.coinMilestoneTitle,
    this.coinMilestoneMeaning,
    this.cityName,
  });
}
