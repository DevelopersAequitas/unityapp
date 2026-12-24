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
            stop('You got disconnected. Join again.');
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
            stop('We couldn’t connect your audio. Join again.');
          }
        });
      }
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
