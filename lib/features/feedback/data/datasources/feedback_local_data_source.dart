import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/feedback/data/models/feedback_category_model.dart';

abstract class FeedbackLocalDataSource {
  Future<bool> isFeedbackSubmitted();
  Future<void> markFeedbackSubmitted();
  List<FeedbackCategoryModel>? getCachedCategories();
  void cacheCategories(List<FeedbackCategoryModel> categories);
}

class FeedbackLocalDataSourceImpl implements FeedbackLocalDataSource {
  static const String _kFeedbackSubmittedKey = 'has_submitted_feedback';
  List<FeedbackCategoryModel>? _cachedCategories;

  @override
  Future<bool> isFeedbackSubmitted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kFeedbackSubmittedKey) ?? false;
  }

  @override
  Future<void> markFeedbackSubmitted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFeedbackSubmittedKey, true);
  }

  @override
  List<FeedbackCategoryModel>? getCachedCategories() {
    return _cachedCategories;
  }

  @override
  void cacheCategories(List<FeedbackCategoryModel> categories) {
    _cachedCategories = categories;
  }
}
