import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/voice/recorded_voice.dart';
import 'package:unity_app/core/voice/voice_format.dart';
import 'package:unity_app/core/voice/voice_recorder_cubit.dart';
import 'package:unity_app/core/voice/voice_recording_service.dart';

class _FakeService implements VoiceRecordingService {
  _FakeService({this.granted = true, this.clip});
  final bool granted;
  final RecordedVoice? clip;
  bool cancelled = false;

  @override
  Future<bool> start() async => granted;
  @override
  Future<RecordedVoice?> stop() async => clip;
  @override
  Future<void> cancel() async => cancelled = true;
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Stream<double> levels() => Stream.fromIterable(const [0.2, 0.8]);
  @override
  Future<void> dispose() async {}
}

void main() {
  test('records, then returns the clip on stop', () async {
    const clip = RecordedVoice(path: 'a.m4a', seconds: 5);
    final cubit = VoiceRecorderCubit(_FakeService(clip: clip));
    await cubit.start();
    expect(cubit.state.isRecording, isTrue);
    expect(await cubit.stop(), clip);
    expect(cubit.state.status, VoiceRecorderStatus.idle);
    await cubit.close();
  });

  test('a refused microphone is reported, not thrown', () async {
    final cubit = VoiceRecorderCubit(_FakeService(granted: false));
    await cubit.start();
    expect(cubit.state.status, VoiceRecorderStatus.denied);
    await cubit.close();
  });

  test('a clip that is too short counts as a failure', () async {
    final cubit = VoiceRecorderCubit(_FakeService());
    await cubit.start();
    expect(await cubit.stop(), isNull);
    expect(cubit.state.status, VoiceRecorderStatus.failure);
    await cubit.close();
  });

  test('cancel discards the clip and returns to idle', () async {
    final service = _FakeService();
    final cubit = VoiceRecorderCubit(service);
    await cubit.start();
    await cubit.cancel();
    expect(service.cancelled, isTrue);
    expect(cubit.state.status, VoiceRecorderStatus.idle);
    await cubit.close();
  });

  test('live levels are collected while recording', () async {
    final cubit = VoiceRecorderCubit(_FakeService());
    await cubit.start();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.levels, [0.2, 0.8]);
    await cubit.cancel();
    expect(cubit.state.levels, isEmpty);
    await cubit.close();
  });

  test('pause keeps the time and resume carries on', () async {
    const clip = RecordedVoice(path: 'a.m4a', seconds: 5);
    final cubit = VoiceRecorderCubit(_FakeService(clip: clip));
    await cubit.start();
    await cubit.pause();
    expect(cubit.state.isPaused, isTrue);
    expect(cubit.state.isActive, isTrue);
    await cubit.resume();
    expect(cubit.state.isRecording, isTrue);
    await cubit.pause();
    expect(await cubit.stop(), clip);
    expect(cubit.state.status, VoiceRecorderStatus.idle);
    await cubit.close();
  });

  test('time shows as mm:ss', () => expect(formatVoiceSeconds(75), '01:15'));
}
