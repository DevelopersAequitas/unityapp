import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/voice_format.dart';
import '../../../../core/voice/voice_recorder_cubit.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import 'meeting_pulse_dot.dart';
import 'meeting_waveform.dart';

/// The middle of the Record tab: what the recorder is doing right now, in big
/// plain words. Before recording it says it is ready and what to press. While
/// recording it shows a pulsing dot, "Recording", a large timer and the voice
/// as moving bars. When paused it says Paused. It is always on the screen, so
/// the member never has to guess.
class RecordMeetingStatus extends StatelessWidget {
  const RecordMeetingStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<VoiceRecorderCubit, VoiceRecorderState>(
      builder: (context, s) {
        final live = s.isRecording;
        final accent = s.isActive
            ? (live ? AppColor.error : p.textDisabled)
            : p.accent;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: s.isActive ? accent.withValues(alpha: 0.06) : p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: s.isActive ? accent.withValues(alpha: 0.4) : p.border,
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: s.isActive
                ? _Live(key: const ValueKey('live'), state: s)
                : const _Ready(key: ValueKey('ready')),
          ),
        );
      },
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.accent.withValues(alpha: 0.1),
          ),
          child: SizedBox(
            width: 64,
            height: 64,
            child: Icon(Icons.mic_none_outlined, size: 32, color: p.accent),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Ready to record',
          style: AppTypography.titleMedium.copyWith(color: p.textPrimary),
        ),
        const SizedBox(height: 4),
        Text(
          'Press Start recording below. It is saved on your phone as you '
          'go, so nothing is lost.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}

class _Live extends StatelessWidget {
  final VoiceRecorderState state;

  const _Live({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final live = state.isRecording;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            MeetingPulseDot(isLive: live),
            const SizedBox(width: 8),
            Text(
              live ? 'Recording' : 'Paused',
              style: AppTypography.titleMedium.copyWith(
                color: live ? AppColor.error : p.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          formatVoiceSeconds(state.seconds),
          style: AppTypography.displayLarge.copyWith(
            color: p.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 16),
        MeetingWaveform(levels: state.levels, isLive: live),
        const SizedBox(height: 12),
        Text(
          live
              ? 'Your meeting is being recorded. Keep this screen open.'
              : 'Recording is paused. Press Resume to carry on.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}
