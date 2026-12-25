import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/rtc_ownership.dart';
import 'talk_api.dart';

class TalkAudio {
  static const _background = MethodChannel('unity/peers_talk');
  RtcEngine? _engine;
  RtcEngineEventHandler? _handler;
  Future<void> _tail = Future.value();
  static const _limit = Duration(seconds: 20);
  Future<void> _queue(Future<void> Function() action) {
    // The phone's audio sometimes never answers. Without a limit, that would
    // hold up leaving, and every join after it.
    final task = _tail.then((_) => action().timeout(_limit));
    _tail = task.catchError((Object _) {});
    return task;
  }

  bool acquire() => RtcOwnership.acquire(this);
  ChannelMediaOptions _options(bool mic, {bool? broadcaster}) =>
      ChannelMediaOptions(
        clientRoleType: mic || broadcaster == true
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        publishMicrophoneTrack: mic,
        publishCameraTrack: false,
        autoSubscribeAudio: true,
        autoSubscribeVideo: false,
      );
  Future<void> connect(
    TalkGrant grant, {
    required void Function() renew,
    required void Function(String) state,
    required void Function(int) speaking,
  }) => _queue(() async {
    if (Platform.isAndroid) {
      _background.setMethodCallHandler((call) async {
        if (call.method == 'leave') state('Leave');
      });
      await _background.invokeMethod<void>('start', {'mic': false});
    }
    final engine = _engine = createAgoraRtcEngine();
    await engine.initialize(
      RtcEngineContext(
        appId: grant.app,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );
    final handler = _handler = RtcEngineEventHandler(
      onTokenPrivilegeWillExpire: (_, _) => renew(),
      onRequestToken: (_) => renew(),
      onConnectionStateChanged: (_, s, _) {
        if (s == ConnectionStateType.connectionStateConnected) {
          state('Connected');
        }
        if (s == ConnectionStateType.connectionStateReconnecting) {
          state('Reconnecting…');
        }
        if (s == ConnectionStateType.connectionStateFailed) state('Failed');
      },
      onAudioVolumeIndication: (_, speakers, _, _) {
        var peak = 15;
        int? active;
        for (final speaker in speakers) {
          if ((speaker.volume ?? 0) > peak && speaker.uid != null) {
            peak = speaker.volume!;
            active = speaker.uid == 0 ? grant.uid : speaker.uid!;
          }
        }
        if (active != null) speaking(active);
      },
    );
    engine.registerEventHandler(handler);
    await engine.enableAudio();
    await engine.enableLocalAudio(false);
    await engine.enableAudioVolumeIndication(
      interval: 350,
      smooth: 3,
      reportVad: true,
    );
    await engine.joinChannel(
      token: grant.token,
      channelId: grant.channel,
      uid: grant.uid,
      options: _options(false),
    );
  });

  /// Leaves the call but keeps the audio ready for [rejoin].
  Future<void> pause() => _queue(() async {
    final engine = _engine;
    if (engine == null) return;
    await engine.muteLocalAudioStream(true);
    await engine.enableLocalAudio(false);
    await engine.leaveChannel();
  });
  Future<void> rejoin(TalkGrant grant) => _queue(() async {
    final engine = _engine!;
    await engine.leaveChannel();
    await engine.enableLocalAudio(false);
    await engine.joinChannel(
      token: grant.token,
      channelId: grant.channel,
      uid: grant.uid,
      options: _options(false),
    );
  });
  Future<void> applyGrant(TalkGrant grant, {required bool publish}) => _queue(
    () async {
      final engine = _engine!;
      await engine.renewToken(grant.token);
      // Keep local audio closed while the role and channel permissions change.
      await engine.muteLocalAudioStream(true);
      await engine.enableLocalAudio(false);
      await engine.setClientRole(
        role: publish
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
      );
      await engine.updateChannelMediaOptions(
        _options(false, broadcaster: publish),
      );
    },
  );
  Future<bool> permission() async =>
      (await Permission.microphone.request()).isGranted;
  Future<void> microphone(bool enabled) => _queue(() async {
    final engine = _engine!;
    if (!enabled) await engine.muteLocalAudioStream(true);
    if (Platform.isAndroid) {
      await _background.invokeMethod<void>('start', {'mic': enabled});
    }
    await engine.enableLocalAudio(enabled);
    await engine.updateChannelMediaOptions(_options(enabled));
    if (enabled) await engine.muteLocalAudioStream(false);
  });
  Future<void> close() => _queue(() async {
    final engine = _engine;
    _engine = null;
    try {
      if (engine != null) {
        if (_handler != null) engine.unregisterEventHandler(_handler!);
        try {
          await engine.leaveChannel();
        } catch (_) {}
        await engine.release();
      }
    } finally {
      // A close that finishes late must not touch the call that came after it.
      if (_engine == null) {
        if (Platform.isAndroid && RtcOwnership.owns(this)) {
          _background.setMethodCallHandler(null);
          try {
            await _background.invokeMethod<void>('stop');
          } catch (_) {}
        }
        _handler = null;
        RtcOwnership.release(this);
      }
    }
  });
}
