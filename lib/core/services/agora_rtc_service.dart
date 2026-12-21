import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:agora_token_service/agora_token_service.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../constants/agora_constants.dart';
import 'rtc_ownership.dart';

class AgoraRtcService {
  RtcEngine? _engine;
  bool _isInitialized = false;
  bool _isSpeakerphone = true;
  AudioRoute _currentAudioRoute = AudioRoute.routeSpeakerphone;

  RtcEngine? get engine => _engine;
  bool get isInitialized => _isInitialized;
  bool get isSpeakerphone => _isSpeakerphone;
  AudioRoute get currentAudioRoute => _currentAudioRoute;

  /// Generate an RTC token dynamically if a certificate is provided
  static String generateRtcToken({
    required String channelId,
    String? appId,
    String? appCertificate,
    int uid = 0,
    int expireSeconds = 86400, // 24 hours
  }) {
    final cert = appCertificate ?? '';
    if (cert.isEmpty) return '';
    try {
      final expireTimestamp =
          (DateTime.now().millisecondsSinceEpoch ~/ 1000) + expireSeconds;
      return RtcTokenBuilder.build(
        appId: appId ?? AgoraConstants.appId,
        appCertificate: cert,
        channelName: channelId,
        uid: uid.toString(),
        role: RtcRole.publisher,
        expireTimestamp: expireTimestamp,
      );
    } catch (e) {
      debugPrint('Failed to generate Agora RTC token: $e');
      return '';
    }
  }

  /// Request microphone and camera permissions required for Agora RTC
  static Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();

    final micGranted = statuses[Permission.microphone]?.isGranted ?? false;
    final camGranted = statuses[Permission.camera]?.isGranted ?? false;
    return micGranted && camGranted;
  }

  Future<RtcEngine>? _initFuture;

  /// Initialize Agora RTC Engine with configured App ID
  Future<RtcEngine> initialize({
    String? appId,
    required RtcEngineEventHandler eventHandler,
  }) async {
    if (!RtcOwnership.acquire(this)) {
      throw StateError('Leave Group Discussion before starting a video call.');
    }
    try {
      await WakelockPlus.enable();
    } catch (_) {}

    if (_engine != null && _isInitialized) {
      _engine!.registerEventHandler(eventHandler);
      return _engine!;
    }
    if (_initFuture != null) {
      final engine = await _initFuture!;
      engine.registerEventHandler(eventHandler);
      return engine;
    }
    _initFuture = _doInitialize(appId: appId, eventHandler: eventHandler);
    try {
      return await _initFuture!;
    } catch (_) {
      await dispose();
      _initFuture = null;
      rethrow;
    }
  }

  Future<RtcEngine> _doInitialize({
    String? appId,
    required RtcEngineEventHandler eventHandler,
  }) async {
    final targetAppId = (appId != null && appId.trim().isNotEmpty)
        ? appId.trim()
        : AgoraConstants.appId;
    _engine = createAgoraRtcEngine();

    await _engine!.initialize(
      RtcEngineContext(
        appId: targetAppId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );

    _engine!.registerEventHandler(eventHandler);

    await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
    await _engine!.enableVideo();
    await _engine!.enableAudio();
    await _engine!.enableLocalAudio(true);
    await _engine!.enableLocalVideo(true);
    await _engine!.setDefaultAudioRouteToSpeakerphone(true);
    await _engine!.startPreview();

    _isInitialized = true;
    return _engine!;
  }

  /// Join a video/audio channel
  Future<void> joinChannel({
    required String channelId,
    String? token,
    int uid = 0,
    ClientRoleType role = ClientRoleType.clientRoleBroadcaster,
  }) async {
    if (_engine == null) {
      throw StateError('Agora engine is not initialized');
    }

    try {
      await WakelockPlus.enable();
    } catch (_) {}

    final tokenToUse = (token != null && token.isNotEmpty)
        ? token
        : generateRtcToken(channelId: channelId, uid: uid);

    debugPrint(
      'Agora joining channel "$channelId" (has token: ${tokenToUse.isNotEmpty})',
    );

    await _engine!.joinChannel(
      token: tokenToUse,
      channelId: channelId,
      uid: uid,
      options: ChannelMediaOptions(
        clientRoleType: role,
        publishCameraTrack: true,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
      ),
    );
    await _engine!.muteLocalVideoStream(false);
    await _engine!.muteLocalAudioStream(false);
  }

  /// Leave the current channel
  Future<void> leaveChannel() async {
    if (_engine != null) {
      try {
        await _engine!.leaveChannel();
      } catch (e) {
        debugPrint('Agora leaveChannel error: $e');
      }
    }
  }

  /// Switch between front and back camera
  Future<void> switchCamera() async {
    if (_engine != null) {
      await _engine!.switchCamera();
    }
  }

  /// Toggle mute/unmute microphone
  Future<void> toggleMuteAudio(bool isMuted) async {
    if (_engine != null) {
      await _engine!.muteLocalAudioStream(isMuted);
    }
  }

  /// Toggle camera on/off
  Future<void> toggleMuteVideo(bool isVideoDisabled) async {
    if (_engine != null) {
      await _engine!.muteLocalVideoStream(isVideoDisabled);
      await _engine!.enableLocalVideo(!isVideoDisabled);
      if (!isVideoDisabled) {
        await _engine!.startPreview();
      }
    }
  }

  /// Toggle or set speakerphone state
  Future<void> setEnableSpeakerphone(bool enable) async {
    if (_engine != null) {
      try {
        await _engine!.setEnableSpeakerphone(enable);
        _isSpeakerphone = enable;
        if (enable) {
          _currentAudioRoute = AudioRoute.routeSpeakerphone;
        } else {
          _currentAudioRoute = AudioRoute.routeEarpiece;
        }
      } catch (e) {
        debugPrint('Agora setEnableSpeakerphone error: $e');
      }
    }
  }

  /// Route audio to a specific output device (Speaker, Earpiece, Bluetooth, Headset)
  Future<void> selectAudioRoute(AudioRoute route) async {
    if (_engine == null) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        int targetRoute = -1;
        switch (route) {
          case AudioRoute.routeSpeakerphone:
          case AudioRoute.routeLoudspeaker:
            targetRoute = 3;
            break;
          case AudioRoute.routeEarpiece:
            targetRoute = 1;
            break;
          case AudioRoute.routeBluetoothDeviceHfp:
            targetRoute = 5;
            break;
          case AudioRoute.routeHeadset:
          case AudioRoute.routeHeadsetnomic:
            targetRoute = 0;
            break;
          case AudioRoute.routeUsb:
            targetRoute = 6;
            break;
          default:
            targetRoute = -1;
            break;
        }
        try {
          await _engine!.setRouteInCommunicationMode(targetRoute);
          _currentAudioRoute = route;
          _isSpeakerphone = (route == AudioRoute.routeSpeakerphone ||
              route == AudioRoute.routeLoudspeaker);
          return;
        } catch (e) {
          debugPrint(
            'setRouteInCommunicationMode error: $e, falling back to setEnableSpeakerphone',
          );
        }
      }

      final isSpeaker = (route == AudioRoute.routeSpeakerphone ||
          route == AudioRoute.routeLoudspeaker);
      await _engine!.setEnableSpeakerphone(isSpeaker);
      _isSpeakerphone = isSpeaker;
      _currentAudioRoute = route;
    } catch (e) {
      debugPrint('Agora selectAudioRoute error: $e');
    }
  }

  /// Check whether speakerphone is currently enabled
  Future<bool> isSpeakerphoneEnabled() async {
    if (_engine != null) {
      try {
        final enabled = await _engine!.isSpeakerphoneEnabled();
        _isSpeakerphone = enabled;
        return enabled;
      } catch (e) {
        debugPrint('Agora isSpeakerphoneEnabled error: $e');
      }
    }
    return _isSpeakerphone;
  }

  /// Update internally when routing changed from SDK
  void updateAudioRoute(int routing) {
    switch (routing) {
      case 0:
        _currentAudioRoute = AudioRoute.routeHeadset;
        _isSpeakerphone = false;
        break;
      case 1:
        _currentAudioRoute = AudioRoute.routeEarpiece;
        _isSpeakerphone = false;
        break;
      case 2:
        _currentAudioRoute = AudioRoute.routeHeadsetnomic;
        _isSpeakerphone = false;
        break;
      case 3:
      case 4:
        _currentAudioRoute = AudioRoute.routeSpeakerphone;
        _isSpeakerphone = true;
        break;
      case 5:
        _currentAudioRoute = AudioRoute.routeBluetoothDeviceHfp;
        _isSpeakerphone = false;
        break;
      case 6:
        _currentAudioRoute = AudioRoute.routeUsb;
        _isSpeakerphone = false;
        break;
      default:
        _currentAudioRoute = AudioRoute.routeDefault;
        break;
    }
  }

  /// Release and clean up engine
  Future<void> dispose() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}

    if (_engine != null) {
      try {
        await _engine!.stopPreview();
        await _engine!.leaveChannel();
        await _engine!.release();
      } catch (e) {
        debugPrint('Agora dispose error: $e');
      } finally {
        _engine = null;
        _isInitialized = false;
        _initFuture = null;
      }
    }
    RtcOwnership.release(this);
  }
}
