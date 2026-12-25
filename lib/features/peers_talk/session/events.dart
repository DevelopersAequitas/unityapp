part of '../talk_session.dart';

extension TalkEventHandling on TalkSession {
  void _event(String type, Json payload) {
    final seq = payload['_sequence'];
    if (seq is int) {
      if (seq < _version) {
        unawaited(sync());
        return;
      }
      if (seq > _version + 1) chatVersion++;
      _version = seq;
    }
    final handOwner =
        _owner(payload) ?? _handOwners[payload['hand_id']?.toString()];
    final handId = (payload['hand_id'] ?? payload['id'])?.toString();
    if (!globalRoom && type == 'hand_raised' && handOwner != null) {
      _raisedIds.add(handOwner);
      if (handId != null &&
          !rows(
            snapshot['pending_hands'],
          ).any((hand) => hand['id']?.toString() == handId)) {
        _handOwners[handId] = handOwner;
        snapshot = {
          ...snapshot,
          'pending_hands': [
            ...rows(snapshot['pending_hands']),
            {
              ...payload,
              'id': handId,
              'hand_id': handId,
              'user_id': handOwner,
              'status': 'pending',
            },
          ],
        };
      }
      emit();
    } else if (!globalRoom &&
        const {
          'hand_lowered',
          'hand_declined',
          'hand_approved',
          'hand_cancelled',
        }.contains(type) &&
        handOwner != null) {
      _raisedIds.remove(handOwner);
      if (type == 'hand_approved') _approvedListeners.add(handOwner);
      if (handId != null) _handOwners.remove(handId);
      snapshot = {
        ...snapshot,
        'pending_hands': rows(snapshot['pending_hands'])
            .where(
              (hand) =>
                  (hand['id'] ?? hand['hand_id'])?.toString() != handId &&
                  _owner(hand) != handOwner,
            )
            .toList(),
      };
      emit();
    }
    final myUserId = _owner(snapshot['my_participant'] as Json? ?? {});
    if (!globalRoom && handOwner != null && handOwner == myUserId) {
      if (type == 'hand_approved') {
        _raised = false;
        handApproved = true;
        emit();
        unawaited(sync());
      } else if (type == 'hand_declined' || type == 'hand_cancelled') {
        _raised = false;
        handApproved = false;
        emit();
        unawaited(sync());
      }
    }
    if (!globalRoom &&
        type == 'hand_declined' &&
        (handOwner == null ||
            handOwner == _owner(snapshot['my_participant'] as Json? ?? {}))) {
      _raised = false;
      handApproved = false;
      emit();
    }
    if (type == 'chat_message' && payload['message'] is Json) {
      receiveMessages([payload['message'] as Json]);
    }
    // The socket has just come up, so messages may have been missed until now.
    if (type == 'sync') _chatStale = true;
    if (type == 'message_reaction' || type == 'sync') {
      chatVersion++;
      emit();
    }
    if (type == 'session_ended' || type == 'participant_removed') {
      stop(
        payload['reason'] == 'duration_expired'
            ? 'Time’s up! This GD has ended.'
            : 'This GD isn’t available anymore.',
        remote: true,
      );
      return;
    }
    if (type == 'speaker_invite_received') {
      invitation = payload['invite_id']?.toString();
      emit();
    }
    final mine = payload['user_id'] == snapshot['my_participant']?['user_id'];
    if (type == 'mute_changed' && mine && payload['is_muted'] == true) {
      unawaited(setMic(false));
    }
    if (type == 'role_changed' && (mine || payload['user_id'] == null)) {
      if (payload['can_publish_audio'] == false) unawaited(_blockPublishing());
      refresh();
    }
    _applyToPeople(type, payload);
    _syncSoon();
  }
}
