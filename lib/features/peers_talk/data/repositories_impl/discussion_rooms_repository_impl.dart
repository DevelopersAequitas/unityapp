import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../domain/entities/discussion_rooms_page_entity.dart';
import '../../domain/entities/discussion_session_entity.dart';
import '../../domain/repositories/discussion_rooms_repository.dart';
import '../../talk_session.dart';
import '../datasources/discussion_rooms_data_source.dart';
import '../models/discussion_draft_model.dart';
import 'discussion_guard.dart';

class DiscussionRoomsRepositoryImpl implements DiscussionRoomsRepository {
  const DiscussionRoomsRepositoryImpl(this._dataSource, {this.loadIndustries});
  final DiscussionRoomsDataSource _dataSource;
  final Future<Map<String, String>> Function()? loadIndustries;

  @override
  Future<DiscussionRoomsPageEntity> getRooms({
    required DiscussionRoomFilter filter,
    String search = '',
    String? cursor,
    String? industryId,
    String? chapterId,
  }) => guardDiscussion(() async {
    final page = await _dataSource.getRooms(
      mine: filter == DiscussionRoomFilter.mine,
      search: search,
      cursor: cursor,
      industryId: industryId,
      status: switch (filter) {
        DiscussionRoomFilter.upcoming => 'scheduled',
        DiscussionRoomFilter.live => 'live',
        _ => null,
      },
      scope: switch (filter) {
        DiscussionRoomFilter.circles => 'circle',
        DiscussionRoomFilter.chapter => 'chapter',
        _ => null,
      },
      scopeId: chapterId,
    );
    return page.toEntity(mineSearch: search);
  });

  @override
  Future<Map<String, String>> getIndustries() async =>
      await loadIndustries?.call() ?? const {};

  @override
  Future<DiscussionRoomEntity> getRoom(String id) =>
      guardDiscussion(() async => (await _dataSource.getRoom(id)).toEntity());

  @override
  Future<void> setReminder(String id, {required bool enabled}) =>
      guardDiscussion(() => _dataSource.setReminder(id, enabled: enabled));

  @override
  Future<void> cancel(String id) =>
      guardDiscussion(() => _dataSource.cancel(id));

  @override
  Future<void> update(DiscussionRoomEntity room, DiscussionDraftEntity draft) =>
      guardDiscussion(
        () => _dataSource.update(
          room.id,
          DiscussionDraftModel(draft).toUpdateJson(room),
        ),
      );

  @override
  Future<String> create(DiscussionDraftEntity draft) => guardDiscussion(
    () => _dataSource.create(DiscussionDraftModel(draft).toCreateJson()),
  );

  @override
  Future<DiscussionInvitesEntity> invite(String id, List<String> peerIds) =>
      guardDiscussion(() async {
        final result = await _dataSource.invite(id, peerIds);
        return DiscussionInvitesEntity(
          sent: int.tryParse('${result['invited_count']}'),
          confirmed: TalkSession.confirmedInvites(result, peerIds),
        );
      });
}
