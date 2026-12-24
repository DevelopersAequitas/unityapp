import '../entities/discussion_highlights_entity.dart';

abstract class DiscussionHighlightsRepository {
  Future<DiscussionHighlightsEntity> getHighlights();
}
