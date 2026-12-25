part of '../talk_session.dart';

extension TalkConnection on TalkSession {
  Future<void> enter(Json target, {bool start = false}) async {
    if (joining || closing || room != null) {
      throw const TalkError('You’re already in a GD. Leave it first.');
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
        start
            ? ApiEndpoints.peersTalkRoomStart(id)
            : ApiEndpoints.peersTalkSessionAction(
                id,
                ApiEndpoints.peersTalkJoin,
              ),
      );
      if (!valid(epoch)) return;
      _grant = TalkGrant.parse(raw, expected: start ? null : id);
      _manager = raw['can_manage'] == true;
      _realtime = raw['realtime'] is Json ? raw['realtime'] as Json : null;
      room = target;
      endsAt = DateTime.tryParse(
        (raw.containsKey('ends_at') ? raw['ends_at'] : target['ends_at'])
                ?.toString() ??
            '',
      );
      mini = false;
      _schedule(epoch);
      if (_grant!.waiting) {
        status = TalkSession.waitingStatus;
      } else {
        await _startAudio(epoch, _grant!);
      }
      if (!valid(epoch)) return;
      _heartbeat = Timer.periodic(const Duration(seconds: 30), (_) async {
        try {
          await api.post(_action(ApiEndpoints.peersTalkHeartbeat));
        } catch (e) {
          if (valid(epoch)) _failure(e);
        }
      });
      // Without the live socket, polling is how Peers appear and disappear.
      _poll = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_events?.connected == true && timer.tick.isOdd) return;
        sync();
      });
      _pollChat(epoch);
      await sync();
    } catch (e) {
      if (valid(epoch)) {
        await leave();
        throw e is TalkError
            ? e
            : const TalkError('We couldn’t start your audio. Try again.');
      }
    } finally {
      if (valid(epoch)) {
        joining = false;
        emit();
      }
    }
  }

  /// Turns the audio on, the first time or again after waiting alone.
  Future<void> _startAudio(int epoch, TalkGrant grant) async {
    status = 'Connecting…';
    emit();
    if (_audioOpen) {
      await audio.rejoin(grant);
    } else {
      _audioOpen = true;
      await audio.connect(
        grant,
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
            stop('You got disconnected. Join again.');
            return;
          }
          if (value == 'Connected') {
            _connectTimeout?.cancel();
            sync();
          }
          if (!waiting) status = value;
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
    }
    if (!valid(epoch) || status == 'Connected') return;
    _connectTimeout?.cancel();
    _connectTimeout = Timer(const Duration(seconds: 30), () {
      if (valid(epoch) && status != 'Connected' && !waiting) {
        stop('We couldn’t connect your audio. Join again.');
      }
    });
  }

  /// Follows a renewed [next]: audio on, off or just refreshed.
  Future<void> _applyAudio(int epoch, TalkGrant next) async {
    final wasWaiting = waiting;
    if (next.waiting) {
      status = TalkSession.waitingStatus;
      if (wasWaiting) return;
      _connectTimeout?.cancel();
      mic = false;
      // Saved first, so a late signal from the old call is ignored.
      _grant = next;
      await audio.pause();
    } else if (wasWaiting) {
      // Saved first, or the "Connected" signal could arrive too early to count.
      _grant = next;
      try {
        await _startAudio(epoch, next);
      } catch (_) {
        if (valid(epoch)) stop('We couldn’t start your audio. Join again.');
      }
    } else {
      await audio.applyGrant(next, publish: next.publish);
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
}
