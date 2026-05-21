import 'package:unity/features/feedback/domain/entities/feedback_category.dart';
import 'package:unity/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:unity/features/feedback/data/datasources/feedback_remote_data_source.dart';
import 'package:unity/features/feedback/data/datasources/feedback_local_data_source.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  final FeedbackRemoteDataSource remoteDataSource;
  final FeedbackLocalDataSource localDataSource;

  FeedbackRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<List<FeedbackCategory>> getCategories() async {
    // 1. Try local in-memory cache
    final cached = localDataSource.getCachedCategories();
    if (cached != null) {
      return cached;
    }

    // 2. Fetch from remote and cache
    final remoteList = await remoteDataSource.getCategories();
    localDataSource.cacheCategories(remoteList);
    return remoteList;
  }

  @override
  Future<Map<String, dynamic>> submitFeedback({
    required String subject,
    required String category,
    required String question,
    List<String>? media,
  }) async {
    final response = await remoteDataSource.submitFeedback(
      subject: subject,
      category: category,
      question: question,
      media: media,
    );
    // Mark as submitted locally on success
    if (response['success'] == true) {
      await markFeedbackSubmitted();
    }
    return response;
  }

  @override
  Future<bool> isFeedbackSubmitted() {
    return localDataSource.isFeedbackSubmitted();
  }

  @override
  Future<void> markFeedbackSubmitted() {
    return localDataSource.markFeedbackSubmitted();
  }
}
