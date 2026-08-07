import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unity/features/voice_input/domain/repositories/voice_repository.dart';
import 'package:unity/features/voice_input/domain/services/permission_service.dart';
import 'package:unity/features/voice_input/data/services/voice_recorder_service.dart';
import 'package:unity/features/voice_input/data/services/speech_recognition_service.dart';
import 'voice_input_event.dart';
import 'voice_input_state.dart';

class VoiceInputBloc extends Bloc<VoiceInputEvent, VoiceInputState>
    with WidgetsBindingObserver {
  final VoiceRecorderService _recorderService;
  final SpeechRecognitionService _speechService;
  final PermissionService _permissionService;
  final VoiceRepository _voiceRepository;

  Timer? _recordingTimer;

  VoiceInputBloc({
    required VoiceRecorderService recorderService,
    required SpeechRecognitionService speechService,
    required PermissionService permissionService,
    required VoiceRepository voiceRepository,
  })  : _recorderService = recorderService,
        _speechService = speechService,
        _permissionService = permissionService,
        _voiceRepository = voiceRepository,
        super(const VoiceInputState()) {
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);

    // Event Handlers
    on<StartRecordingEvent>(_onStartRecording);
    on<StopRecordingEvent>(_onStopRecording);
    on<CancelRecordingEvent>(_onCancelRecording);
    on<PauseRecordingEvent>(_onPauseRecording);
    on<ResumeRecordingEvent>(_onResumeRecording);
    on<RestartRecordingEvent>(_onRestartRecording);
    on<DurationTickEvent>(_onDurationTick);
    on<SpeechResultEvent>(_onSpeechResult);
    on<SpeechTimeoutEvent>(_onSpeechTimeout);
    on<ErrorOccurredEvent>(_onErrorOccurred);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If app goes to background or is interrupted (e.g. phone call),
    // finalize and save the recording immediately so progress is not lost.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (this.state.status == VoiceInputStatus.recording) {
        add(StopRecordingEvent());
      }
    }
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    _recordingTimer?.cancel();
    _recorderService.dispose();
    return super.close();
  }

  // ─── Event Handlers ────────────────────────────────────────────────────────

  Future<void> _onStartRecording(
    StartRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    // If already recording, stop first
    if (state.status == VoiceInputStatus.recording) {
      add(StopRecordingEvent());
      await Future.delayed(const Duration(milliseconds: 300));
    }

    emit(state.copyWith(
      status: VoiceInputStatus.requestingPermission,
      mode: event.mode,
    ));

    try {
      // Check permissions
      final micGranted = await _permissionService.hasMicrophonePermission();
      final speechGranted =
          await _permissionService.hasSpeechRecognitionPermission();

      if (!micGranted || !speechGranted) {
        final requestMic = await _permissionService.requestMicrophonePermission();
        final requestSpeech =
            await _permissionService.requestSpeechRecognitionPermission();

        if (!requestMic || !requestSpeech) {
          final micPermanentlyDenied =
              await _permissionService.isMicrophonePermanentlyDenied();
          final speechPermanentlyDenied =
              await _permissionService.isSpeechRecognitionPermanentlyDenied();

          emit(state.copyWith(
            status: VoiceInputStatus.permissionDenied,
            isPermanentlyDenied:
                micPermanentlyDenied || speechPermanentlyDenied,
          ));
          return;
        }
      }

      // Initialize speech recognition for both modes
      final initialized = await _speechService.initialize(
        onError: (err) => add(ErrorOccurredEvent(err)),
        onStatus: (status) => _handleSpeechStatus(status),
      );

      if (!initialized) {
        emit(state.copyWith(
          status: VoiceInputStatus.failure,
          errorMessage: 'Speech recognition engine failed to initialize.',
        ));
        return;
      }

      String? path;

      // Android microphone lock bypass: do not run physical recorder on Android
      if (!Platform.isAndroid) {
        path = await _recorderService.startRecording(fieldId: event.fieldId);
      } else {
        final appDocDir = await getApplicationDocumentsDirectory();
        path = '${appDocDir.path}/voice_inputs/voice_${event.fieldId}_placeholder.m4a';
      }

      // Start listening (runs on-device speech recognition in both modes)
      await _speechService.startListening(
        onResult: (words) => add(SpeechResultEvent(words)),
        onError: (err) => add(ErrorOccurredEvent(err)),
        onStatus: (status) => _handleSpeechStatus(status),
      );

      // Start duration timer
      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        add(DurationTickEvent(state.durationSeconds + 1));
      });

      emit(state.copyWith(
        status: VoiceInputStatus.recording,
        activeFieldId: event.fieldId,
        originalText: event.originalText,
        liveTranscription: '',
        accumulatedTranscription: '',
        durationSeconds: 0,
        audioPath: path,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: VoiceInputStatus.failure,
        errorMessage: 'Failed to start recording: ${e.toString()}',
      ));
    }
  }

  Future<void> _onStopRecording(
    StopRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    if (state.status != VoiceInputStatus.recording &&
        state.status != VoiceInputStatus.restarting) {
      return;
    }

    _recordingTimer?.cancel();
    emit(state.copyWith(status: VoiceInputStatus.stopping));

    try {
      String? audioPath;
      if (!Platform.isAndroid) {
        audioPath = await _recorderService.stopRecording();
      } else {
        // Create an empty dummy file or placeholder on Android
        final appDocDir = await getApplicationDocumentsDirectory();
        final voiceDir = Directory('${appDocDir.path}/voice_inputs');
        if (!await voiceDir.exists()) {
          await voiceDir.create(recursive: true);
        }
        audioPath = '${voiceDir.path}/voice_${state.activeFieldId}_placeholder.m4a';
        final file = File(audioPath);
        if (!await file.exists()) {
          await file.writeAsBytes([]); // write empty bytes
        }
      }
      await _speechService.stopListening();

      // Finalize transcription using actual spoken words
      final transcription = state.fullTranscription;

      // Trigger the AI Improvement hook (mock implementation for now)
      final improvedText = await _voiceRepository.processTranscription(
        text: transcription,
        audioPath: audioPath ?? '',
        action: 'improve_grammar',
      );

      emit(state.copyWith(
        status: VoiceInputStatus.success,
        liveTranscription: improvedText,
        accumulatedTranscription: '',
        audioPath: audioPath,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: VoiceInputStatus.failure,
        errorMessage: 'Failed to save recording: ${e.toString()}',
      ));
    }
  }

  Future<void> _onCancelRecording(
    CancelRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    _recordingTimer?.cancel();
    if (state.mode == VoiceInputMode.chatGPT) {
      await _recorderService.cancelRecording();
    } else {
      if (!Platform.isAndroid) {
        await _recorderService.cancelRecording();
      } else if (state.activeFieldId != null) {
        // Clean up placeholder file on Android
        try {
          final appDocDir = await getApplicationDocumentsDirectory();
          final filePath = '${appDocDir.path}/voice_inputs/voice_${state.activeFieldId}_placeholder.m4a';
          final file = File(filePath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
      await _speechService.cancelListening();
    }

    // Reset back to initial state
    emit(const VoiceInputState(status: VoiceInputStatus.initial));
  }

  Future<void> _onPauseRecording(
    PauseRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    if (state.status == VoiceInputStatus.recording ||
        state.status == VoiceInputStatus.restarting) {
      _recordingTimer?.cancel();
      if (state.mode == VoiceInputMode.chatGPT) {
        await _recorderService.pauseRecording();
      } else {
        if (!Platform.isAndroid) {
          await _recorderService.pauseRecording();
        }
        await _speechService.stopListening();
      }
      emit(state.copyWith(status: VoiceInputStatus.paused));
    }
  }

  Future<void> _onResumeRecording(
    ResumeRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    if (state.status == VoiceInputStatus.paused) {
      if (state.mode == VoiceInputMode.chatGPT) {
        await _recorderService.resumeRecording();
      } else {
        if (!Platform.isAndroid) {
          await _recorderService.resumeRecording();
        }
        await _speechService.startListening(
          onResult: (words) => add(SpeechResultEvent(words)),
          onError: (err) => add(ErrorOccurredEvent(err)),
          onStatus: (status) => _handleSpeechStatus(status),
        );
      }

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        add(DurationTickEvent(state.durationSeconds + 1));
      });
      emit(state.copyWith(status: VoiceInputStatus.recording));
    }
  }

  Future<void> _onRestartRecording(
    RestartRecordingEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    if (state.activeFieldId == null) return;

    _recordingTimer?.cancel();
    if (state.mode == VoiceInputMode.chatGPT) {
      await _recorderService.cancelRecording();
    } else {
      if (!Platform.isAndroid) {
        await _recorderService.cancelRecording();
      } else {
        // Clean up placeholder file on Android
        try {
          final appDocDir = await getApplicationDocumentsDirectory();
          final filePath = '${appDocDir.path}/voice_inputs/voice_${state.activeFieldId}_placeholder.m4a';
          final file = File(filePath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
      await _speechService.cancelListening();
    }

    // Re-trigger start recording for the same field
    add(StartRecordingEvent(
      fieldId: state.activeFieldId!,
      originalText: state.originalText,
      mode: state.mode,
    ));
  }

  void _onDurationTick(
    DurationTickEvent event,
    Emitter<VoiceInputState> emit,
  ) {
    if (state.status == VoiceInputStatus.recording) {
      emit(state.copyWith(durationSeconds: event.duration));
    }
  }

  void _onSpeechResult(
    SpeechResultEvent event,
    Emitter<VoiceInputState> emit,
  ) {
    if (state.status == VoiceInputStatus.recording ||
        state.status == VoiceInputStatus.restarting) {
      emit(state.copyWith(liveTranscription: event.recognizedWords));
    }
  }

  Future<void> _onSpeechTimeout(
    SpeechTimeoutEvent event,
    Emitter<VoiceInputState> emit,
  ) async {
    if (state.status != VoiceInputStatus.recording) return;

    // Transition current words into accumulated transcription
    final currentFull = state.fullTranscription;
    emit(state.copyWith(
      status: VoiceInputStatus.restarting,
      accumulatedTranscription: currentFull,
      liveTranscription: '',
    ));

    // Yield to the event loop and allow native Android engine to complete teardown
    await Future.delayed(const Duration(milliseconds: 350));

    // Guard against status changes during delay (e.g. if user clicked Done)
    if (state.status != VoiceInputStatus.restarting) return;

    try {
      // Restart speech recognition session
      await _speechService.startListening(
        onResult: (words) => add(SpeechResultEvent(words)),
        onError: (err) => add(ErrorOccurredEvent(err)),
        onStatus: (status) => _handleSpeechStatus(status),
      );
      
      // Go back to recording status
      emit(state.copyWith(status: VoiceInputStatus.recording));
    } catch (e) {
      emit(state.copyWith(
        status: VoiceInputStatus.failure,
        errorMessage: 'Failed to restart speech engine: ${e.toString()}',
      ));
    }
  }

  void _onErrorOccurred(
    ErrorOccurredEvent event,
    Emitter<VoiceInputState> emit,
  ) {
    final errorMsg = event.error.toLowerCase();

    // Recovery 1: Intercept silence timeouts and restart
    if (errorMsg.contains('no match') || errorMsg.contains('error_no_match')) {
      add(SpeechTimeoutEvent());
      return;
    }

    // Recovery 2: Intercept Google client speech engine conflicts and restart
    if (errorMsg.contains('client') || errorMsg.contains('error_client') || errorMsg.contains('timeout')) {
      if (state.status == VoiceInputStatus.recording) {
        debugPrint('[VoiceInputBloc] Recovering transient speech client error: $errorMsg');
        add(SpeechTimeoutEvent());
        return;
      }
    }

    _recordingTimer?.cancel();
    if (state.mode == VoiceInputMode.chatGPT) {
      _recorderService.cancelRecording();
    } else {
      _recorderService.cancelRecording();
      _speechService.cancelListening();
    }

    emit(state.copyWith(
      status: VoiceInputStatus.failure,
      errorMessage: event.error,
    ));
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  void _handleSpeechStatus(String status) {
    if (status == 'notListening' && state.status == VoiceInputStatus.recording) {
      add(SpeechTimeoutEvent());
    }
  }
}
