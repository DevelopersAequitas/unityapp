import 'package:unity/features/feedback/domain/repositories/feedback_repository.dart';

class SubmitFeedbackUseCase {
  final FeedbackRepository repository;

  SubmitFeedbackUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String subject,
    required String category,
    required String question,
    List<String>? media,
  }) {
    return repository.submitFeedback(
      subject: subject,
      category: category,
      question: question,
      media: media,
    );
  }
}
