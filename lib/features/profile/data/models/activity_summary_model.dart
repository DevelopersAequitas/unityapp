import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';

class ActivitySummaryModel extends ActivitySummaryEntity {
  const ActivitySummaryModel({
    required super.userId,
    required super.fromDate,
    required super.toDate,
    required super.totalActivityCount,
    required super.activities,
  });

  factory ActivitySummaryModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return ActivitySummaryModel(
      userId: data['user_id'] ?? '',
      fromDate: data['from_date'] ?? '',
      toDate: data['to_date'] ?? '',
      totalActivityCount: data['total_activity_count'] ?? 0,
      activities: (data['activities'] as List? ?? [])
          .map<ActivityItemEntity>((item) => ActivityItemModel.fromJson(item))
          .toList(),
    );
  }
}

class ActivityItemModel extends ActivityItemEntity {
  const ActivityItemModel({
    required super.key,
    required super.label,
    required super.count,
  });

  factory ActivityItemModel.fromJson(Map<String, dynamic> json) {
    return ActivityItemModel(
      key: json['key'] ?? '',
      label: json['label'] ?? '',
      count: json['count'] ?? 0,
    );
  }
}
