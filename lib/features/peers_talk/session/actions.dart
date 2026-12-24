part of '../talk_session.dart';

extension TalkActions on TalkSession {
  Future<void> act(String path, {Json? body, bool delete = false}) async {
    if (_grant == null) return;
    final epoch = _epoch;
    final ownHand =
        path == ApiEndpoints.peersTalkHands ||
        path == '${ApiEndpoints.peersTalkHands}/me';
    if (ownHand && delete) return;
    final decision =
        !ownHand && path.startsWith('${ApiEndpoints.peersTalkHands}/')
        ? path.split('/')[1]
        : null;
    final handAction = ownHand || decision != null;
    if (globalRoom && handAction) return;
    if (ownHand) {
      if (changingHand) return;
      _changingHand = true;
    }
    if (decision != null && (!isHost || !_deciding.add(decision))) return;
    final decidingUser = decision == null
        ? null
        : _handOwners[decision] ??
              _owner(
                rows(
                  snapshot['pending_hands'],
                ).firstWhere((h) => h['id'] == decision, orElse: () => {}),
              );
    if (handAction) emit();
    try {
      await api.request(
        _action(path),
        method: delete ? 'DELETE' : 'POST',
        body: body,
      );
      if (!valid(epoch)) return;
      if (path == ApiEndpoints.peersTalkEnd) {
        await leave(remote: true);
        return;
      }
      if (handAction) {
        _handRevision++;
        if (ownHand) {
          _raised = !canSpeak && invitation == null;
          if (_raised) handApproved = false;
        } else {
          if (decidingUser != null) {
            _raisedIds.remove(decidingUser);
            _settledHands.add(decidingUser);
            if (path.endsWith('/approve')) {
              _approvedListeners.add(decidingUser);
            }
          }
          snapshot = {
            ...snapshot,
            'pending_hands': rows(
              snapshot['pending_hands'],
            ).where((h) => h['id']?.toString() != decision).toList(),
          };
        }
        error = '';
        unawaited(sync());
        return;
      }
      if (path.endsWith('/decline') &&
          path.startsWith(ApiEndpoints.peersTalkSpeakerInvites)) {
        invitation = null;
        error = '';
        emit();
        unawaited(sync());
        return;
      }
      error = '';
      await sync();
    } catch (e) {
      if (decision != null && decidingUser != null) {
        _settledHands.remove(decidingUser);
        _raisedIds.add(decidingUser);
        _handOwners[decision] = decidingUser;
      }
      if (valid(epoch)) _failure(e);
    } finally {
      if (handAction && valid(epoch)) {
        if (ownHand) _changingHand = null;
        _deciding.remove(decision);
        emit();
      }
    }
  }
}
