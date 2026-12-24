import '../entities/discussion_history_entity.dart';
import '../repositories/discussion_history_repository.dart';

class GetDiscussionHistoryUseCase {
  const GetDiscussionHistoryUseCase(this._repository);
  final DiscussionHistoryRepository _repository;

  Future<DiscussionHistoryPageEntity> call(int page) =>
      _repository.getPage(page);
}
