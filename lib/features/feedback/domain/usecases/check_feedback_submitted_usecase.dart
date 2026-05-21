import 'package:unity/features/feedback/domain/repositories/feedback_repository.dart';

class CheckFeedbackSubmittedUseCase {
  final FeedbackRepository repository;

  CheckFeedbackSubmittedUseCase(this.repository);

  Future<bool> call() {
    return repository.isFeedbackSubmitted();
  }
}
