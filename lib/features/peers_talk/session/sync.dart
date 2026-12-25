part of '../talk_session.dart';

extension TalkSync on TalkSession {
  Future<void> sync() async {
    if (_grant == null) return;
    if (_syncing) {
      _dirty = true;
      return;
    }
    final epoch = _epoch;
    _syncing = true;
    final handRevision = _handRevision;
    try {
      final data = await api.request(base);
      if (!valid(epoch)) return;
      if (data['status'] != 'live') {
        stop(
          data['ended_reason'] == 'duration_expired'
              ? 'Time’s up! This GD has ended.'
              : 'This GD has ended.',
          remote: true,
        );
        return;
      }
      final me = data['my_participant'];
      final version = data['snapshot_version'];
      if (version is int) {
        // The first list of Peers always counts, or the room would never load.
        if (version < _version && peopleLoaded) return;
        _version = version;
      }
      final wasRaised = raised;
      if (data['can_manage'] is bool) _manager = data['can_manage'] == true;
      final handStatus = data['my_hand_request']?['status']?.toString();
      if (!globalRoom &&
          handRevision == _handRevision &&
          data.containsKey('my_hand_request')) {
        _raised = handStatus == 'pending';
      }
      if (data.containsKey('my_pending_invite')) {
        invitation = data['my_pending_invite']?['id']?.toString();
      }
      for (final key in ['allow_chat', 'allow_raised_hands']) {
        if (data[key] is bool) room = {...room!, key: data[key]};
      }
      if (me is Json) {
        final handWasApproved =
            !globalRoom &&
            ((handStatus == 'approved' &&
                    snapshot['my_hand_request']?['status'] != 'approved') ||
                (wasRaised && me['can_publish_audio'] == true));
        if (handWasApproved) {
          handApproved = true;
          _approvedListeners.add(me['user_id'].toString());
          _raised = false;
        }
        final uid = segment(me['user_id']);
        if (_events == null) {
          _events = TalkEvents(api, session, uid, (type, payload) {
            if (valid(epoch)) _event(type, payload);
          }, realtime: _realtime);
          unawaited(_events!.connect());
        }
        if (me['can_publish_audio'] == false) await _blockPublishing();
        if (me['is_muted'] == true &&
            snapshot['my_participant']?['is_muted'] == false &&
            mic) {
          await setMic(false);
        }
        if (!valid(epoch)) return;
        // The server turns the audio on with the second Peer, and off again
        // when only one is left.
        final audioChanged =
            data['agora_ready'] is bool && data['agora_ready'] == waiting;
        if (audioChanged ||
            me['role'] != role ||
            me['can_publish_audio'] != _grant?.publish) {
          await refresh();
        }
      }
      if (!valid(epoch)) return;
      if (data.containsKey('ends_at')) {
        endsAt = DateTime.tryParse(data['ends_at']?.toString() ?? '');
      }
      _trackHands(data);
      snapshot = handRevision == _handRevision
          ? data
          : {...data, 'pending_hands': snapshot['pending_hands']};
      emit();
      if (!_chatLoaded || _chatStale) unawaited(_refreshChat(epoch));
      await _refreshPeople(epoch);
      if (!valid(epoch)) return;
      peopleLoaded = true;
      if (error == _refreshError || error == _connectionError) error = '';
    } catch (e) {
      if (valid(epoch)) _failure(e);
    } finally {
      if (valid(epoch)) {
        _syncing = false;
        emit();
        if (_dirty) {
          _dirty = false;
          sync();
        }
      }
    }
  }
}
