import 'dart:async';
import '../../../../core/constants/api_endpoints.dart';
import '../../talk_session.dart';
import '../models/raised_hand_model.dart';

abstract class RaisedHandsDataSource {
  Stream<RaisedHandsSnapshotModel> watch();
  Future<void> setRaised(bool raised);
  Future<void> decide({required String requestId, required bool approve});
}

class TalkSessionRaisedHandsDataSource implements RaisedHandsDataSource {
  TalkSessionRaisedHandsDataSource(this._session);
  final TalkSession _session;

  RaisedHandsSnapshotModel _snapshot() => RaisedHandsSnapshotModel(
    raisedUserIds: _session.raisedUserIds,
    pendingHands: _session.pendingHands
        .map(RaisedHandModel.fromJson)
        .where((hand) => hand.id.isNotEmpty && hand.userId.isNotEmpty)
        .toList(growable: false),
    isRaised: _session.raised,
    ownUserId: _session.snapshot['my_participant']?['user_id']?.toString(),
    approvedUserIds: _session.approvedUserIds,
  );

  @override
  Stream<RaisedHandsSnapshotModel> watch() {
    late final StreamController<RaisedHandsSnapshotModel> controller;
    void publish() {
      if (!controller.isClosed) controller.add(_snapshot());
    }

    controller = StreamController<RaisedHandsSnapshotModel>(
      onListen: () {
        _session.addListener(publish);
        controller.add(_snapshot());
      },
      onCancel: () => _session.removeListener(publish),
    );
    return controller.stream;
  }

  @override
  Future<void> setRaised(bool raised) =>
      _session.act(ApiEndpoints.peersTalkHands, delete: !raised);

  @override
  Future<void> decide({required String requestId, required bool approve}) =>
      _session.act(
        ApiEndpoints.peersTalkHandDecision(requestId, approve: approve),
      );
}
