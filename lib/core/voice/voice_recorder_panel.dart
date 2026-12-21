import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';
import 'recorded_voice.dart';
import 'voice_format.dart';
import 'voice_level_bars.dart';
import 'voice_record_button.dart';
import 'voice_recorder_cubit.dart';
import 'voice_recording_service.dart';

/// Tap to record, tap to stop. Hands the finished clip to [onRecorded].
///
/// Drop it into any screen that needs a voice clip. It asks for microphone
/// access only when the member taps record, and explains a refusal inline.
class VoiceRecorderPanel extends StatelessWidget {
  final ValueChanged<RecordedVoice> onRecorded;
  final String idleLabel;

  /// Replace in tests to avoid the real microphone.
  final VoiceRecordingService? service;

  const VoiceRecorderPanel({
    super.key,
    required this.onRecorded,
    this.idleLabel = 'Tap to record',
    this.service,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VoiceRecorderCubit(
        service ?? RecordVoiceService(),
        onAutoStopped: onRecorded,
      ),
      child: _Body(onRecorded: onRecorded, idleLabel: idleLabel),
    );
  }
}

class _Body extends StatelessWidget {
  final ValueChanged<RecordedVoice> onRecorded;
  final String idleLabel;

  const _Body({required this.onRecorded, required this.idleLabel});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final muted = dark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    return BlocBuilder<VoiceRecorderCubit, VoiceRecorderState>(
      builder: (context, s) {
        final cubit = context.read<VoiceRecorderCubit>();
        final recording = s.isActive;
        final paused = s.isPaused;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              recording ? formatVoiceSeconds(s.seconds) : idleLabel,
              style:
                  (recording
                          ? AppTypography.titleLarge
                          : AppTypography.bodyLarge)
                      .copyWith(color: recording ? text : muted),
            ),
            const SizedBox(height: 8),
            if (recording) VoiceLevelBars(levels: s.levels),
            if (recording)
              Text(
                paused
                    ? 'Paused. Tap play to continue.'
                    : 'Recording. Tap stop to keep it.',
                style: AppTypography.bodySmall.copyWith(color: muted),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (recording)
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: 'Discard',
                    icon: Icon(Icons.delete_outline, size: 24, color: muted),
                    onPressed: cubit.cancel,
                  ),
                if (recording) const SizedBox(width: 8),
                VoiceRecordButton(
                  recording: recording,
                  paused: paused,
                  onTap: () async {
                    HapticFeedback.mediumImpact();
                    if (!recording) {
                      await cubit.start();
                      return;
                    }
                    final voice = await cubit.stop();
                    if (voice != null) onRecorded(voice);
                  },
                ),
                if (recording) const SizedBox(width: 8),
                if (recording)
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: paused ? 'Resume' : 'Pause',
                    icon: Icon(
                      paused
                          ? Icons.play_circle_outline
                          : Icons.pause_circle_outline,
                      size: 32,
                      color: AppColor.primaryBlue,
                    ),
                    onPressed: paused ? cubit.resume : cubit.pause,
                  ),
              ],
            ),
            if (s.status == VoiceRecorderStatus.denied)
              _hint(
                'Microphone access is off. Allow it in Settings to record.',
                muted,
              ),
            if (s.status == VoiceRecorderStatus.failure)
              _hint(
                'Could not record. Hold on a little longer and try again.',
                AppColor.error,
              ),
          ],
        );
      },
    );
  }

  Widget _hint(String message, Color color) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: AppTypography.bodySmall.copyWith(color: color),
    ),
  );
}
