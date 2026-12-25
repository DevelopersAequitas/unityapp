part of '../talk_session.dart';

/// The message of [TalkApi] when the phone is offline.
const _connectionError = 'Your connection dropped. Try again.';
const _refreshError = 'We couldn’t refresh this GD. Trying again…';

extension TalkAccess on TalkSession {
  Future<void> _recover() async {
    if (_recovering || _grant == null) return;
    _recovering = true;
    final epoch = _epoch;
    status = 'Reconnecting…';
    emit();
    try {
      await _blockPublishing();
      if (!valid(epoch)) return;
      final raw = await api.post(_action(ApiEndpoints.peersTalkJoin));
      if (!valid(epoch)) return;
      final next = TalkGrant.parse(raw, expected: session);
      _grant!.verifyRenewal(next);
      if (next.waiting || waiting) {
        await _applyAudio(epoch, next);
      } else {
        await audio.rejoin(next);
      }
      if (!valid(epoch)) return;
      _grant = next;
      if (raw['can_manage'] is bool) _manager = raw['can_manage'] == true;
      _publishBlocked = !next.publish;
      _schedule(epoch);
      await sync();
    } catch (_) {
      if (valid(epoch)) stop('Your audio timed out. Join again.');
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
    error = e is TalkError ? e.message : _refreshError;
    emit();
  }

  Future<void> refresh({String? accept}) async {
    if (_grant == null || _refreshing || _recovering) return;
    final epoch = _epoch;
    _refreshing = true;
    try {
      final raw = await api.post(
        accept == null
            ? _action(ApiEndpoints.peersTalkToken)
            : _action(
                ApiEndpoints.peersTalkSpeakerInviteAccept(segment(accept)),
              ),
      );
      if (!valid(epoch)) return;
      final next = TalkGrant.parse(raw, expected: session);
      _grant!.verifyRenewal(next);
      if (!next.publish) await _blockPublishing();
      if (!valid(epoch)) return;
      await _applyAudio(epoch, next);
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
}
