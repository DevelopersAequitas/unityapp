part of '../talk_session.dart';

extension TalkHands on TalkSession {
  Iterable<Json> get pendingHands => globalRoom
      ? const []
      : rows(snapshot['pending_hands'])
            .where(
              (hand) => hand['status'] == null || hand['status'] == 'pending',
            )
            .where((hand) => !_deciding.contains(hand['id']?.toString()));
  String? _owner(Json p) =>
      (p['user_id'] ??
              p['peer_id'] ??
              (p['user'] is Json ? p['user']['id'] : null))
          ?.toString();

  bool handRaised(Json p) {
    if (globalRoom) return false;
    final id = _owner(p);
    if (id != null && _settledHands.contains(id)) return false;
    if (id != null &&
        id == snapshot['my_participant']?['user_id']?.toString()) {
      return raised;
    }
    return _raisedIds.contains(id) ||
        p['hand_raised'] == true ||
        p['has_raised_hand'] == true ||
        (id != null && pendingHands.any((hand) => _owner(hand) == id));
  }

  void _trackHands(Json data) {
    if (globalRoom) {
      _raisedIds.clear();
      _handOwners.clear();
      _settledHands.clear();
      _approvedListeners.clear();
      return;
    }
    // Older servers can return an approved listener in the next stage list.
    final previouslyRaised = {
      ..._raisedIds,
      ...listeners.where(handRaised).map(_owner),
    };
    final pending = rows(data['pending_hands']);
    if (data['raised_hand_user_ids'] is List) {
      _raisedIds
        ..clear()
        ..addAll(
          (data['raised_hand_user_ids'] as List).whereType<String>().where(
            (id) => !_settledHands.contains(id),
          ),
        );
    }
    for (final hand in pending) {
      final id = _owner(hand);
      if (id != null && hand['id'] != null) {
        _handOwners[hand['id'].toString()] = id;
      }
    }
    for (final p in rows(data['stage'])) {
      final id = _owner(p);
      if (id != null &&
          p['role'] == 'speaker' &&
          (_handOwners.containsValue(id) ||
              previouslyRaised.contains(id) ||
              p['hand_status'] == 'approved')) {
        _approvedListeners.add(id);
        _raisedIds.remove(id);
      }
    }
    if (data.containsKey('pending_hands')) {
      final ids = pending.map((h) => h['id']?.toString()).toSet();
      _handOwners.removeWhere((key, _) => !ids.contains(key));
    }
  }

  bool _inAudience(Json p) =>
      globalRoom ||
      p['role'] == 'listener' ||
      (p['role'] == 'speaker' && _approvedListeners.contains(_owner(p)));
  List<Json> get stage =>
      rows(snapshot['stage']).where((p) => !_inAudience(p)).toList();
  List<Json> get audience {
    final seen = <String>{};
    final all = [
      for (final p in [
        ...rows(snapshot['stage']).where(_inAudience),
        ...listeners,
      ])
        if (_owner(p) == null || seen.add(_owner(p)!))
          {...p, 'role': 'listener'},
    ];
    if (!globalRoom) return all;
    // Me, then open mics, then everyone else in the order they came.
    final me = snapshot['my_participant'];
    final myId = me is Json ? me['user_id'] : null;
    bool isMe(Json p) => myId != null && p['user_id'] == myId;
    bool isOpen(Json p) => p['is_muted'] == false;
    return [
      ...all.where(isMe),
      if (me is Json && me['user'] is Json && !all.any(isMe)) me,
      ...all.where((p) => !isMe(p) && isOpen(p)),
      ...all.where((p) => !isMe(p) && !isOpen(p)),
    ];
  }

  int get audienceCount {
    final total = snapshot['listener_count'];
    if (total is! int) return audience.length;
    // Everyone can speak in Open Mic, so the server counts them as speakers.
    if (globalRoom) return count;
    final ids = listeners.map(_owner).toSet();
    final moved = rows(
      snapshot['stage'],
    ).where((p) => _inAudience(p) && !ids.contains(_owner(p))).length;
    return total + moved;
  }

  void dismissHandApproval() {
    handApproved = false;
    emit();
  }
}
