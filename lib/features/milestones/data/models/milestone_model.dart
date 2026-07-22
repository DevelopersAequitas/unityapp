import '../../domain/entities/milestone_entity.dart';

class MilestoneItemModel {
  final String medalRank;
  final String title;
  final String meaning;
  final int threshold;
  final int coinsEarned;
  final DateTime? achievedAt;

  MilestoneItemModel({
    required this.medalRank,
    required this.title,
    required this.meaning,
    required this.threshold,
    this.coinsEarned = 0,
    this.achievedAt,
  });

  factory MilestoneItemModel.fromJson(Map<String, dynamic> json) {
    return MilestoneItemModel(
      medalRank: json['medal_rank']?.toString() ?? 'Bronze',
      title: json['title']?.toString() ?? 'Milestone',
      meaning: json['meaning']?.toString() ?? '',
      threshold: (json['threshold'] as num?)?.toInt() ??
          (json['coins_earned'] as num?)?.toInt() ??
          0,
      coinsEarned: (json['coins_earned'] as num?)?.toInt() ??
          (json['threshold'] as num?)?.toInt() ??
          0,
      achievedAt: json['achieved_at'] != null
          ? DateTime.tryParse(json['achieved_at'].toString())
          : null,
    );
  }

  MilestoneItemEntity toEntity() {
    return MilestoneItemEntity(
      medalRank: medalRank,
      title: title,
      meaning: meaning,
      threshold: threshold,
      coinsEarned: coinsEarned,
      achievedAt: achievedAt,
    );
  }
}

class NextMilestoneModel {
  final String medalRank;
  final String title;
  final int threshold;
  final int coinsNeeded;
  final double progressPercentage;

  NextMilestoneModel({
    required this.medalRank,
    required this.title,
    required this.threshold,
    required this.coinsNeeded,
    required this.progressPercentage,
  });

  factory NextMilestoneModel.fromJson(Map<String, dynamic> json) {
    return NextMilestoneModel(
      medalRank: json['medal_rank']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      threshold: (json['threshold'] as num?)?.toInt() ?? 0,
      coinsNeeded: (json['coins_needed'] as num?)?.toInt() ?? 0,
      progressPercentage:
          (json['progress_percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  NextMilestoneEntity toEntity() {
    return NextMilestoneEntity(
      medalRank: medalRank,
      title: title,
      threshold: threshold,
      coinsNeeded: coinsNeeded,
      progressPercentage: progressPercentage,
    );
  }
}

class LatestMilestoneModel {
  final int currentCoinsBalance;
  final MilestoneItemModel? currentMilestone;
  final NextMilestoneModel? nextMilestone;

  LatestMilestoneModel({
    required this.currentCoinsBalance,
    this.currentMilestone,
    this.nextMilestone,
  });

  factory LatestMilestoneModel.fromJson(Map<String, dynamic> json) {
    return LatestMilestoneModel(
      currentCoinsBalance:
          (json['current_coins_balance'] as num?)?.toInt() ?? 0,
      currentMilestone: json['current_milestone'] != null
          ? MilestoneItemModel.fromJson(
              json['current_milestone'] as Map<String, dynamic>)
          : null,
      nextMilestone: json['next_milestone'] != null
          ? NextMilestoneModel.fromJson(
              json['next_milestone'] as Map<String, dynamic>)
          : null,
    );
  }

  LatestMilestoneEntity toEntity() {
    return LatestMilestoneEntity(
      currentCoinsBalance: currentCoinsBalance,
      currentMilestone: currentMilestone?.toEntity(),
      nextMilestone: nextMilestone?.toEntity(),
    );
  }
}
