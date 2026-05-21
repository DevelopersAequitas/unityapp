import 'package:unity/features/feedback/domain/entities/feedback_category.dart';
import 'package:unity/features/feedback/domain/repositories/feedback_repository.dart';

class GetFeedbackCategoriesUseCase {
  final FeedbackRepository repository;

  GetFeedbackCategoriesUseCase(this.repository);

  Future<List<FeedbackCategory>> call() {
    return repository.getCategories();
  }
}
