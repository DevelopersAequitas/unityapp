part of '../talk_session.dart';

extension TalkLeaving on TalkSession {
  void stop(String message, {bool remote = false}) {
    error = message;
    unawaited(leave(remote: remote));
  }

  Future<void> leave({bool remote = false}) async {
    if (closing) return;
    final previous = session;
    ++_epoch;
    closing = true;
    for (final t in [
      _poll,
      _heartbeat,
      _renew,
      _expiry,
      _silence,
      _connectTimeout,
      _soon,
      _chatPoll,
    ]) {
      t?.cancel();
    }
    _events?.close();
    _events = null;
    _grant = null;
    room = null;
    mini = false;
    joinedReset();
    emit();
    try {
      await audio.close();
    } catch (_) {}
    if (!remote && previous.isNotEmpty) {
      try {
        await api.post(
          ApiEndpoints.peersTalkSessionAction(
            previous,
            ApiEndpoints.peersTalkLeave,
          ),
        );
      } catch (_) {
        error = 'Your audio is off, but we couldn’t confirm you left.';
      }
    }
    closing = false;
    emit();
  }

  void joinedReset() {
    invitedPeers.clear();
    _version = 0;
    _recovering = false;
    _publishBlocked = false;
    joining = false;
    _dirty = false;
    _syncing = false;
    _refreshing = false;
    _changingMic = false;
    mic = false;
    _raised = false;
    _changingHand = null;
    _deciding.clear();
    handApproved = false;
    speaking = null;
    invitation = null;
    snapshot = {};
    _manager = false;
    _raisedIds.clear();
    _settledHands.clear();
    _handOwners.clear();
    _approvedListeners.clear();
    endsAt = null;
    listeners = [];
    peopleLoaded = false;
    _people.clear();
    _messages = [];
    _seenMessages.clear();
    _chatLoaded = false;
    _chatStale = false;
    _realtime = null;
    unreadMessages = 0;
    _loadingChat = false;
    _chatOpen = false;
    _lastPage = 1;
    _turn = 1;
    _loadingMore = false;
    status = '';
    _audioOpen = false;
  }
}
