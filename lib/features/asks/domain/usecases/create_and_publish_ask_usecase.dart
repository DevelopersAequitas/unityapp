import '../entities/ask_submission_entity.dart';
import '../repositories/asks_repository.dart';

class CreateAndPublishAskUseCase {
  final AsksRepository repository;

  CreateAndPublishAskUseCase({required this.repository});

  Future<String?> execute(AskSubmissionEntity submission) async {
    final askId = await repository.createAskDraft(submission);
    if (askId == null || askId.isEmpty) {
      throw Exception('Could not create your Ask. Please try again.');
    }
    if (!await repository.saveAskDetails(askId: askId, submission: submission)) {
      throw Exception('Could not save your Ask details. Please try again.');
    }
    if (!await repository.saveAskFilters(askId: askId, submission: submission)) {
      throw Exception('Could not save your audience. Check your selection and try again.');
    }
    final published = await repository.publishAsk(
      askId,
      postToTimeline: submission.postToTimeline,
      submission: submission,
    );
    if (!published) {
      throw Exception('Could not confirm publication. Check My Asks before retrying.');
    }
    return askId;
  }
}
