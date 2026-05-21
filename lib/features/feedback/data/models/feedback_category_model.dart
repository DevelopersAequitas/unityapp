import 'package:unity/features/feedback/domain/entities/feedback_category.dart';

class FeedbackCategoryModel extends FeedbackCategory {
  const FeedbackCategoryModel({
    required super.id,
    required super.name,
  });

  factory FeedbackCategoryModel.fromJson(Map<String, dynamic> json) {
    return FeedbackCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}
