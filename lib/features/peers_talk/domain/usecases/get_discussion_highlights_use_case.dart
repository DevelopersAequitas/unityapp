import '../entities/discussion_highlights_entity.dart';
import '../repositories/discussion_highlights_repository.dart';

class GetDiscussionHighlightsUseCase {
  const GetDiscussionHighlightsUseCase(this._repository);
  final DiscussionHighlightsRepository _repository;

  Future<DiscussionHighlightsEntity> call() => _repository.getHighlights();
}
