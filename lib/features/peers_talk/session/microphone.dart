part of '../talk_session.dart';

extension TalkMicrophone on TalkSession {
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
          await api.post(_action(ApiEndpoints.peersTalkMute), {
            'is_muted': false,
          });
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
            await api.post(_action(ApiEndpoints.peersTalkMute), {
              'is_muted': true,
            });
          } catch (e) {
            if (valid(epoch)) _failure(e);
          }
        }
      }
    } catch (_) {
      if (valid(epoch)) stop('Your microphone isn’t available. Join again.');
    } finally {
      if (valid(epoch) && change == _micChange) {
        _changingMic = false;
        emit();
      }
    }
  }
}
