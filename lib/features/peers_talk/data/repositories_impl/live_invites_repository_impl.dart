import '../../domain/entities/discussion_session_entity.dart';
import '../../domain/repositories/live_invites_repository.dart';
import '../../talk_session.dart';
import '../datasources/live_invites_data_source.dart';
import 'discussion_guard.dart';

class LiveInvitesRepositoryImpl implements LiveInvitesRepository {
  const LiveInvitesRepositoryImpl(this._dataSource);
  final LiveInvitesDataSource _dataSource;

  @override
  Stream<DiscussionInviteAccessEntity> watchAccess() => _dataSource.watch().map(
    (_) => DiscussionInviteAccessEntity(
      canInvite: _dataSource.canInvite,
      excludedIds: _dataSource.excludedIds,
    ),
  );

  @override
  Future<DiscussionInvitesEntity> invite(List<String> peerIds) =>
      guardDiscussion(() async {
        final result = await _dataSource.invite(peerIds);
        final confirmed = TalkSession.confirmedInvites(result, peerIds);
        _dataSource.markInvited(confirmed);
        return DiscussionInvitesEntity(
          sent: int.tryParse('${result['invited_count']}'),
          confirmed: confirmed,
        );
      });

  @override
  Future<int> message(Set<String> peerIds) => _dataSource.message(peerIds);
}
