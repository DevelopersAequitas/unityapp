import '../entities/discussion_failure.dart';
import '../entities/discussion_rooms_page_entity.dart';
import '../repositories/discussion_rooms_repository.dart';

class GetDiscussionRoomsUseCase {
  const GetDiscussionRoomsUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );

  Future<DiscussionRoomsPageEntity> call({
    required DiscussionRoomFilter filter,
    String search = '',
    String? cursor,
    String? industryId,
    String? chapterId,
  }) async {
    final byIndustry = filter == DiscussionRoomFilter.industry;
    if (byIndustry && !_uuid.hasMatch(industryId ?? '')) {
      throw const DiscussionFailure(
        'Your industry isn’t linked to GDs yet. Check All to find one.',
      );
    }
    return _repository.getRooms(
      filter: filter,
      search: search,
      cursor: cursor,
      industryId: byIndustry ? industryId : null,
      chapterId: filter == DiscussionRoomFilter.chapter ? chapterId : null,
    );
  }
}
