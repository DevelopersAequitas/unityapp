import 'dart:async';
import '../../../../core/constants/api_endpoints.dart';
import '../../talk_api.dart';
import '../../talk_session.dart';

/// Works only for the live session it was created in.
class LiveInvitesDataSource {
  LiveInvitesDataSource(this._session) : _sessionId = _session.session;
  final TalkSession _session;
  final String _sessionId;

  bool get canInvite =>
      _session.session == _sessionId && _session.canInvitePeers;
  Set<String> get excludedIds => _session.excludedPeers;

  /// Emits now and whenever the live session changes.
  Stream<void> watch() {
    late final StreamController<void> controller;
    void publish() {
      if (!controller.isClosed) controller.add(null);
    }

    controller = StreamController<void>(
      onListen: () {
        _session.addListener(publish);
        publish();
      },
      onCancel: () => _session.removeListener(publish),
    );
    return controller.stream;
  }

  Future<Json> invite(List<String> peerIds) => _session.api.post(
    ApiEndpoints.peersTalkRoomInvitations(segment(_session.room!['id'])),
    {'user_ids': peerIds},
  );

  void markInvited(Set<String> peerIds) {
    if (canInvite) _session.invitedPeers.addAll(peerIds);
  }

  Future<int> message(Set<String> peerIds) async => canInvite
      ? _session.messageInvitees(_session.room!, live: true, guests: peerIds)
      : peerIds.length;
}
