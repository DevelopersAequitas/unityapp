import 'package:unity/features/impact/domain/entities/impact_history.dart';

class ImpactHistoryModel extends ImpactHistory {
  ImpactHistoryModel({
    required super.id,
    required super.title,
    required super.description,
    required super.activityType,
    required super.createdAt,
  });

  factory ImpactHistoryModel.fromJson(Map<String, dynamic> json) {
    return ImpactHistoryModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      activityType: json['activity_type'] ?? '',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}
