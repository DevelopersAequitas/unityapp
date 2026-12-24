import '../../domain/entities/discussion_failure.dart';
import '../../domain/entities/discussion_session_entity.dart';
import '../../domain/repositories/discussion_session_repository.dart';
import '../../talk_session.dart';
import '../datasources/discussion_rooms_data_source.dart';
import 'discussion_guard.dart';

class DiscussionSessionRepositoryImpl implements DiscussionSessionRepository {
  const DiscussionSessionRepositoryImpl(this._session, this._rooms);
  final TalkSession _session;
  final DiscussionRoomsDataSource _rooms;

  @override
  ActiveDiscussionEntity get active => ActiveDiscussionEntity(
    roomId: _session.room?['id']?.toString(),
    isChanging: _session.joining || _session.closing,
  );

  @override
  Future<void> enter(String roomId, {required bool start}) =>
      guardDiscussion(() async {
        await _session.enter(_rooms.room(roomId), start: start);
        if (_session.room == null) throw DiscussionFailure(_session.error);
      });

  @override
  void minimize() {
    if (_session.room != null) _session.minimize(true);
  }

  @override
  Future<int> messageGuests(
    String roomId, {
    required bool live,
    required Set<String> guestIds,
  }) async {
    if (live && active.roomId == roomId) _session.invitedPeers.addAll(guestIds);
    return _session.messageInvitees(
      _rooms.room(roomId),
      live: live,
      guests: guestIds,
    );
  }
}
