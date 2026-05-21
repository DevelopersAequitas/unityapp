import 'package:unity/features/feedback/domain/entities/feedback_category.dart';

abstract class FeedbackRepository {
  Future<List<FeedbackCategory>> getCategories();
  Future<Map<String, dynamic>> submitFeedback({
    required String subject,
    required String category,
    required String question,
    List<String>? media,
  });
  Future<bool> isFeedbackSubmitted();
  Future<void> markFeedbackSubmitted();
}
