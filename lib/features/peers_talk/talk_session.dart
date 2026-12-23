import 'dart:async';
import 'package:flutter/widgets.dart';
import 'talk_api.dart';
import 'talk_audio.dart';
import 'talk_events.dart';

class TalkSession extends ChangeNotifier with WidgetsBindingObserver {
  TalkSession(
    this.api, {
    TalkAudio? audio,
    this.peerSearch,
    this.sendInviteMessage,
  }) : audio = audio ?? TalkAudio() {
    WidgetsBinding.instance.addObserver(this);
  }
  final TalkApi api;
  final Future<Map<String, Json>> Function(String)? peerSearch;
  final invitedPeers = <String>{};
  final Future<void> Function(String, String)? sendInviteMessage;

  static Set<String> confirmedInvites(Json response, List<String> requested) {
    final ids = response['invited_user_ids'];
    if (ids is List) {
      return requested.toSet().intersection(ids.whereType<String>().toSet());
    }
    return response['invited_count'].toString() == requested.length.toString()
        ? requested.toSet()
        : <String>{};
  }

  Future<int> messageInvitees(
    Json target, {
    required bool live,
    Iterable<String> guests = const [],
  }) async {
    final roles = <String, String>{
      for (final role in ['speaker', 'moderator'])
        if (target['preassigned_${role}_ids'] is List)
          for (final id
              in (target['preassigned_${role}_ids'] as List)
                  .whereType<String>())
            id: role,
    };
    final ids = target['scope'] == 'private'
        ? guests.toSet()
        : roles.keys.toSet();
    final send = sendInviteMessage;
    final start = DateTime.tryParse(target['starts_at'].toString())?.toUtc();
    if (send == null || (!live && start == null)) return ids.length;
    final when = live
        ? 'The discussion is live now.'
        : 'Scheduled for ${start!.toIso8601String().substring(0, 16).replaceFirst("T", " ")} UTC.';
    final duration = target['duration_minutes'];
    final epoch = _epoch;
    var failed = 0;
    Future<void> deliver(String id) async {
      if (!valid(epoch)) {
        failed++;
        return;
      }
      final role = roles[id];
      final asRole = role == null ? '' : ' as a $role';
      try {
        await send(
          id,
          'Group Discussion • ${target["name"]}\nHi! I’d love you to join me$asRole. $when${duration == null ? "" : " Duration: $duration min."}\npeersunity://peers-talk/room/${segment(target["id"])}',
        );
      } catch (_) {
        failed++;
      }
    }

    final recipients = ids.toList();
    for (var i = 0; i < recipients.length; i += 4) {
      await Future.wait(recipients.skip(i).take(4).map(deliver));
    }
    return failed;
  }

  bool get canInvitePeers =>
      role == 'host' &&
      room?['scope'] == 'private' &&
      session.isNotEmpty &&
      peerSearch != null &&
      !closing;
  Set<String> get excludedPeers => {
    ...invitedPeers,
    for (final source in [room, snapshot])
      for (final field in ['invited_user_ids', 'active_participant_ids'])
        if (source?[field] is List)
          ...(source![field] as List).whereType<String>(),
    for (final p in [
      snapshot['my_participant'],
      ...rows(snapshot['stage']),
      ...listeners,
    ])
      if (p is Json && p['user_id'] != null) p['user_id'].toString(),
  };
  final TalkAudio audio;
  TalkGrant? _grant;
  TalkEvents? _events;
  Timer? _poll, _heartbeat, _renew, _expiry, _silence, _connectTimeout;
  int _epoch = 0;
  int _version = 0, chatVersion = 0;
  bool _recovering = false;
  bool get chatAllowed => room?['allow_chat'] == true;
  bool get handsAllowed => !globalRoom && room?['allow_raised_hands'] != false;
  int _micChange = 0;
  bool _publishBlocked = false;
  bool _disposed = false,
      _syncing = false,
      _refreshing = false,
      _changingMic = false,
      _dirty = false;
  bool joining = false,
      closing = false,
      mini = false,
      mic = false,
      _raised = false,
      handApproved = false;
  bool? _changingHand;
  bool get changingHand => _changingHand != null;
  bool get raised => !globalRoom && (_changingHand ?? _raised);
  Set<String> get raisedUserIds => Set.unmodifiable(_raisedIds);
  Set<String> get approvedUserIds => Set.unmodifiable(_approvedListeners);
  final _deciding = <String>{};
  int _handRevision = 0;
  Iterable<Json> get pendingHands => globalRoom
      ? const []
      : rows(snapshot['pending_hands'])
            .where(
              (hand) => hand['status'] == null || hand['status'] == 'pending',
            )
            .where((hand) => !_deciding.contains(hand['id']?.toString()));
  String status = '', error = '';
  Json? room;
  Json snapshot = {};
  DateTime? endsAt;
  List<Json> listeners = [];
  int page = 1, lastPage = 1;
  int? speaking;
  String? invitation;
  String get session => _grant?.session ?? '';
  String get role => _grant?.role ?? 'listener';
  bool get canSpeak => !_publishBlocked && _grant?.publish == true;
  bool get globalRoom =>
      room?['is_global'] == true || room?['id'] == 'room_global';
  bool _manager = false;
  bool get isHost {
    if (!globalRoom) return role == 'host';
    final host = snapshot['host'];
    final hostId =
        snapshot['host_user_id'] ?? (host is Json ? host['id'] : null);
    return _manager &&
        (hostId == null || hostId == snapshot['my_participant']?['user_id']);
  }

  bool get manages => isHost || (!globalRoom && role == 'moderator');
  final _raisedIds = <String>{};
  final _settledHands = <String>{};
  final _approvedListeners = <String>{};
  final _handOwners = <String, String>{};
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
    return [
      for (final p in [
        ...rows(snapshot['stage']).where(_inAudience),
        ...listeners,
      ])
        if (_owner(p) == null || seen.add(_owner(p)!))
          {...p, 'role': 'listener'},
    ];
  }

  int get audienceCount {
    final total = snapshot['listener_count'];
    if (total is! int) return audience.length;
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

  String get base => 'sessions/$session';
  String get name =>
      globalRoom ? 'Open Mic' : room?['name']?.toString() ?? 'Group Discussion';
  int get count =>
      (snapshot['listener_count'] as int? ?? 0) +
      (snapshot['speaker_count'] as int? ?? 0);
  bool valid(int epoch) => !_disposed && epoch == _epoch;
  void emit() {
    if (!_disposed) notifyListeners();
  }

  void minimize(bool value) {
    mini = value;
    emit();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _grant != null) {
      if (!_grant!.expires.isAfter(DateTime.now())) {
        unawaited(_recover());
        return;
      }
      if (!_grant!.renew.isAfter(DateTime.now())) refresh();
      sync();
    }
  }

  Future<void> enter(Json target, {bool start = false}) async {
    if (joining || closing || room != null) {
      throw const TalkError('Leave the current room first.');
    }
    final id = segment(start ? target['id'] : target['session_id']);
    if (!audio.acquire()) {
      throw const TalkError('Finish your other call before joining.');
    }
    final epoch = ++_epoch;
    joining = true;
    error = '';
    emit();
    try {
      final raw = await api.post(
        start ? 'rooms/$id/start' : 'sessions/$id/join',
      );
      if (!valid(epoch)) return;
      _grant = TalkGrant.parse(raw, expected: start ? null : id);
      _manager = raw['can_manage'] == true;
      room = target;
      endsAt = DateTime.tryParse(
        (raw.containsKey('ends_at') ? raw['ends_at'] : target['ends_at'])
                ?.toString() ??
            '',
      );
      status = 'Connecting…';
      mini = false;
      _schedule(epoch);
      await audio.connect(
        _grant!,
        renew: () {
          if (valid(epoch)) refresh();
        },
        state: (value) {
          if (!valid(epoch)) return;
          if (value == 'Leave') {
            unawaited(leave());
            return;
          }
          if (value == 'Failed') {
            stop('Audio disconnected. Please rejoin.');
            return;
          }
          if (value == 'Connected') {
            _connectTimeout?.cancel();
            sync();
          }
          status = value;
          emit();
        },
        speaking: (uid) {
          if (!valid(epoch)) return;
          _silence?.cancel();
          _silence = Timer(const Duration(milliseconds: 900), () {
            speaking = null;
            emit();
          });
          if (speaking != uid) {
            speaking = uid;
            emit();
          }
        },
      );
      if (!valid(epoch)) return;
      if (status != 'Connected') {
        _connectTimeout = Timer(const Duration(seconds: 30), () {
          if (valid(epoch) && status != 'Connected') {
            stop('Audio connection timed out.');
          }
        });
      }
      _heartbeat = Timer.periodic(const Duration(seconds: 30), (_) async {
        try {
          await api.post('$base/heartbeat');
        } catch (e) {
          if (valid(epoch)) _failure(e);
        }
      });
      _poll = Timer.periodic(const Duration(seconds: 10), (_) => sync());
      await sync();
    } catch (e) {
      if (valid(epoch)) {
        await leave();
        throw e is TalkError
            ? e
            : const TalkError('Could not start audio. Please retry.');
      }
    } finally {
      if (valid(epoch)) {
        joining = false;
        emit();
      }
    }
  }

  void _schedule(int epoch) {
    _renew?.cancel();
    _expiry?.cancel();
    final g = _grant!;
    final delay = g.renew.difference(DateTime.now());
    _renew = Timer(
      delay.inSeconds < 5 ? const Duration(seconds: 5) : delay,
      () {
        if (valid(epoch)) refresh();
      },
    );
    _expiry = Timer(g.expires.difference(DateTime.now()), () {
      if (valid(epoch)) unawaited(_recover());
    });
  }

  Future<void> _recover() async {
    if (_recovering || _grant == null) return;
    _recovering = true;
    final epoch = _epoch;
    status = 'Reconnecting…';
    emit();
    try {
      await _blockPublishing();
      if (!valid(epoch)) return;
      final raw = await api.post('$base/join');
      if (!valid(epoch)) return;
      final next = TalkGrant.parse(raw, expected: session);
      _grant!.verifyRenewal(next);
      await audio.rejoin(next);
      if (!valid(epoch)) return;
      _grant = next;
      if (raw['can_manage'] is bool) _manager = raw['can_manage'] == true;
      _publishBlocked = !next.publish;
      _schedule(epoch);
      await sync();
    } catch (_) {
      if (valid(epoch)) stop('Audio access expired. Please rejoin.');
    } finally {
      if (valid(epoch)) {
        _recovering = false;
        emit();
      }
    }
  }

  void _failure(Object e) {
    if (e is TalkError && e.terminal) {
      stop(e.message);
      return;
    }
    error = e is TalkError
        ? e.message
        : 'Unable to refresh the room. Retrying…';
    emit();
  }

  Future<void> refresh({String? accept}) async {
    if (_grant == null || _refreshing || _recovering) return;
    final epoch = _epoch;
    _refreshing = true;
    try {
      final raw = await api.post(
        accept == null
            ? '$base/token'
            : '$base/speaker-invites/${segment(accept)}/accept',
      );
      if (!valid(epoch)) return;
      final next = TalkGrant.parse(raw, expected: session);
      _grant!.verifyRenewal(next);
      if (!next.publish) await _blockPublishing();
      if (!valid(epoch)) return;
      await audio.applyGrant(next, publish: next.publish);
      if (!valid(epoch)) return;
      _grant = next;
      if (raw['can_manage'] is bool) _manager = raw['can_manage'] == true;
      _publishBlocked = !next.publish;
      _schedule(epoch);
      error = '';
      if (accept != null) {
        invitation = null;
        _raised = false;
      }
    } catch (e) {
      if (!valid(epoch)) return;
      _failure(e);
      if (valid(epoch)) {
        _renew?.cancel();
        _renew = Timer(const Duration(seconds: 8), () => refresh());
      }
    } finally {
      if (valid(epoch)) {
        _refreshing = false;
        emit();
      }
    }
  }

  Future<void> _blockPublishing() async {
    _publishBlocked = true;
    if (mic || _changingMic) await setMic(false);
  }

  Future<void> setMic(bool enabled, {bool report = false}) async {
    if (_grant == null || enabled && (!canSpeak || _changingMic)) return;
    final epoch = _epoch;
    final change = ++_micChange;
    _changingMic = true;
    try {
      if (enabled && !await audio.permission()) {
        if (valid(epoch)) error = 'Allow microphone access to speak.';
        return;
      }
      if (!valid(epoch) || change != _micChange || enabled && !canSpeak) return;
      if (report && enabled) {
        try {
          await api.post('$base/mute', {'is_muted': false});
        } catch (e) {
          if (valid(epoch)) _failure(e);
          return;
        }
        if (!valid(epoch) || change != _micChange || !canSpeak) return;
      }
      await audio.microphone(enabled);
      if (valid(epoch) && change == _micChange) {
        mic = enabled;
        error = '';
        if (report && !enabled) {
          try {
            await api.post('$base/mute', {'is_muted': true});
          } catch (e) {
            if (valid(epoch)) _failure(e);
          }
        }
      }
    } catch (_) {
      if (valid(epoch)) stop('Microphone unavailable. Rejoin to retry.');
    } finally {
      if (valid(epoch) && change == _micChange) {
        _changingMic = false;
        emit();
      }
    }
  }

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
    if (type == 'chat_message' ||
        type == 'message_reaction' ||
        type == 'sync') {
      chatVersion++;
      emit();
    }
    if (type == 'session_ended' || type == 'participant_removed') {
      stop(
        payload['reason'] == 'duration_expired'
            ? 'This room ended because the time was up.'
            : 'This session is no longer available.',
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
    sync();
  }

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
              ? 'This room ended because the time was up.'
              : 'This conversation has ended.',
          remote: true,
        );
        return;
      }
      final me = data['my_participant'];
      final version = data['snapshot_version'];
      if (version is int) {
        if (version < _version) return;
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
          });
          unawaited(_events!.connect());
        }
        if (me['can_publish_audio'] == false) await _blockPublishing();
        if (me['is_muted'] == true &&
            snapshot['my_participant']?['is_muted'] == false &&
            mic) {
          await setMic(false);
        }
        if (!valid(epoch)) return;
        if (me['role'] != role || me['can_publish_audio'] != _grant?.publish) {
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
      final people = await api.participants(session, page);
      if (!valid(epoch)) return;
      listeners = rows(people['listeners']);
      lastPage = people['pagination']?['last_page'] as int? ?? 1;
      if (error.startsWith('Unable to refresh') ||
          error.startsWith('Connection interrupted')) {
        error = '';
      }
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

  Future<void> act(String path, {Json? body, bool delete = false}) async {
    if (_grant == null) return;
    final epoch = _epoch;
    final ownHand = path == 'hands' || path == 'hands/me';
    if (ownHand && delete) return;
    final decision = !ownHand && path.startsWith('hands/')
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
        '$base/$path',
        method: delete ? 'DELETE' : 'POST',
        body: body,
      );
      if (!valid(epoch)) return;
      if (path == 'end') {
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
      if (path.endsWith('/decline') && path.startsWith('speaker-invites')) {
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
        await api.post('sessions/$previous/leave');
      } catch (_) {
        error = 'Audio stopped. Server could not confirm leaving.';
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
    page = 1;
    lastPage = 1;
    status = '';
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(leave());
    super.dispose();
  }
}
