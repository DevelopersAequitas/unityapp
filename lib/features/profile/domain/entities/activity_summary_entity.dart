import 'package:equatable/equatable.dart';

class ActivitySummaryEntity extends Equatable {
  final String userId;
  final String fromDate;
  final String toDate;
  final int totalActivityCount;
  final List<ActivityItemEntity> activities;

  const ActivitySummaryEntity({
    required this.userId,
    required this.fromDate,
    required this.toDate,
    required this.totalActivityCount,
    required this.activities,
  });

  @override
  List<Object?> get props => [userId, fromDate, toDate, totalActivityCount, activities];
}

class ActivityItemEntity extends Equatable {
  final String key;
  final String label;
  final int count;

  const ActivityItemEntity({
    required this.key,
    required this.label,
    required this.count,
  });

  @override
  List<Object?> get props => [key, label, count];
}
