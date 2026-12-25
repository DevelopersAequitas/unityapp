part of '../talk_session.dart';

/// The Peers in the room, a page at a time.
extension TalkPeople on TalkSession {
  /// Above this many, a change is worth waiting a moment for: in a full room
  /// something happens every second, on every phone.
  static const _busyRoom = 20;

  int get loadedPages => _people.length;
  bool get hasMorePeople => peopleLoaded && _people.length < _lastPage;

  /// Refreshes the first page, and one of the others in turn.
  Future<void> _refreshPeople(int epoch) async {
    await _loadPage(1, epoch);
    if (!valid(epoch) || _people.length < 2) return;
    _turn = _turn >= _people.length ? 2 : _turn + 1;
    await _loadPage(_turn, epoch);
  }

  /// Whether the next page arrived.
  Future<bool> loadMorePeople() async {
    if (_loadingMore || !hasMorePeople) return false;
    final epoch = _epoch;
    _loadingMore = true;
    try {
      await _loadPage(_people.length + 1, epoch);
      return true;
    } catch (_) {
      return false;
    } finally {
      _loadingMore = false;
      if (valid(epoch)) emit();
    }
  }

  Future<void> _loadPage(int page, int epoch) async {
    final data = await api.participants(session, page);
    if (!valid(epoch)) return;
    _lastPage = data['pagination']?['last_page'] as int? ?? 1;
    _people[page] = rows(data['listeners']);
    _people.removeWhere((number, _) => number > _lastPage && number > 1);
    _gatherPeople();
  }

  /// A Peer can be on two pages for a moment when someone leaves.
  void _gatherPeople() {
    final seen = <Object?>{};
    listeners = [
      for (final page in _people.keys.toList()..sort())
        for (final p in _people[page]!)
          if (_owner(p) == null || seen.add(_owner(p))) p,
    ];
  }

  /// Shows a Peer leaving or changing their mic without asking the server.
  void _applyToPeople(String type, Json payload) {
    final id = payload['user_id'];
    if (id == null || type != 'participant_left' && type != 'mute_changed') {
      return;
    }
    for (final page in _people.keys.toList()) {
      _people[page] = [
        for (final p in _people[page]!)
          if (p['user_id'] != id)
            p
          else if (type == 'mute_changed')
            {...p, 'is_muted': payload['is_muted']},
      ];
    }
    _gatherPeople();
    emit();
  }

  void _syncSoon() {
    if (count <= _busyRoom) {
      sync();
      return;
    }
    if (_soon?.isActive == true) return;
    _soon = Timer(const Duration(seconds: 3), sync);
  }

  /// Who is talking, when they are among the Peers loaded so far.
  String? get speakingName {
    final uid = speaking?.toString();
    if (uid == null) return null;
    for (final p in [...rows(snapshot['stage']), ...listeners]) {
      if (p['rtc_uid']?.toString() != uid) continue;
      if (p['user_id'] == snapshot['my_participant']?['user_id']) {
        return mic ? 'You' : null;
      }
      final user = p['user'];
      return user is Json ? user['display_name']?.toString() : null;
    }
    return null;
  }
}
