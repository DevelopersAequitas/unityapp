import 'package:equatable/equatable.dart';

class MilestoneItemEntity extends Equatable {
  final String medalRank;
  final String title;
  final String meaning;
  final int threshold;
  final int coinsEarned;
  final DateTime? achievedAt;

  const MilestoneItemEntity({
    required this.medalRank,
    required this.title,
    required this.meaning,
    required this.threshold,
    this.coinsEarned = 0,
    this.achievedAt,
  });

  @override
  List<Object?> get props => [
        medalRank,
        title,
        meaning,
        threshold,
        coinsEarned,
        achievedAt,
      ];
}

class NextMilestoneEntity extends Equatable {
  final String medalRank;
  final String title;
  final int threshold;
  final int coinsNeeded;
  final double progressPercentage;

  const NextMilestoneEntity({
    required this.medalRank,
    required this.title,
    required this.threshold,
    required this.coinsNeeded,
    required this.progressPercentage,
  });

  @override
  List<Object?> get props => [
        medalRank,
        title,
        threshold,
        coinsNeeded,
        progressPercentage,
      ];
}

class LatestMilestoneEntity extends Equatable {
  final int currentCoinsBalance;
  final MilestoneItemEntity? currentMilestone;
  final NextMilestoneEntity? nextMilestone;

  const LatestMilestoneEntity({
    required this.currentCoinsBalance,
    this.currentMilestone,
    this.nextMilestone,
  });

  @override
  List<Object?> get props => [
        currentCoinsBalance,
        currentMilestone,
        nextMilestone,
      ];
}
