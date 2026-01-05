class CoinTransaction {
  final String id;
  final String type; // 'earned', 'spent', 'received'
  final String title;
  final String description;
  final int amount; // positive for earned/received, negative for spent
  final DateTime date;
  final String icon;
  final String? activityType; // Activity type from API (e.g., 'business_deal')
  final String? relatedUserName; // Name of the related user

  CoinTransaction({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.amount,
    required this.date,
    required this.icon,
    this.activityType,
    this.relatedUserName,
  });
}

class Milestone {
  final String id;
  final String title;
  final String description;
  final int currentProgress;
  final int targetProgress;
  final int coinReward;
  final bool isCompleted;
  final String icon;

  Milestone({
    required this.id,
    required this.title,
    required this.description,
    required this.currentProgress,
    required this.targetProgress,
    required this.coinReward,
    required this.isCompleted,
    required this.icon,
  });

  double get progressPercentage => (currentProgress / targetProgress).clamp(0.0, 1.0);
}

