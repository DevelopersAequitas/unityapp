import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/recorded_voice.dart';
import '../../../../core/voice/voice_recorder_cubit.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// The recording control at the bottom of the screen. Before recording it is
/// one Start recording button. While recording it becomes Discard, Pause or
/// Resume, and Stop. It steps aside while the keyboard is open.
class RecordMeetingBar extends StatelessWidget {
  final ValueChanged<RecordedVoice> onRecorded;

  const RecordMeetingBar({super.key, required this.onRecorded});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final cubit = context.read<VoiceRecorderCubit>();
    return BlocBuilder<VoiceRecorderCubit, VoiceRecorderState>(
      builder: (context, s) {
        if (keyboard > 0 && !s.isActive) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: SafeArea(
              top: false,
              bottom: keyboard == 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.status == VoiceRecorderStatus.denied ||
                        s.status == VoiceRecorderStatus.failure)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          s.status == VoiceRecorderStatus.denied
                              ? 'Microphone access is off. Allow it in '
                                    'Settings to record.'
                              : 'Could not record. Try again.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: p.danger,
                          ),
                        ),
                      ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: s.isActive
                          ? _Controls(
                              key: const ValueKey('live'),
                              paused: s.isPaused,
                              onDiscard: cubit.cancel,
                              onPauseResume: s.isPaused
                                  ? cubit.resume
                                  : cubit.pause,
                              onStop: () async {
                                HapticFeedback.mediumImpact();
                                final voice = await cubit.stop();
                                if (voice != null) onRecorded(voice);
                              },
                            )
                          : SizedBox(
                              key: const ValueKey('idle'),
                              width: double.infinity,
                              height: 48,
                              child: FilledButton.icon(
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  cubit.start();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.accent,
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(
                                  Icons.mic_none_outlined,
                                  size: 24,
                                  color: AppColor.white,
                                ),
                                label: Text(
                                  'Start recording',
                                  style: AppTypography.bodyLarge.copyWith(
                                    color: AppColor.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  final bool paused;
  final VoidCallback onDiscard;
  final VoidCallback onPauseResume;
  final VoidCallback onStop;

  const _Controls({
    super.key,
    required this.paused,
    required this.onDiscard,
    required this.onPauseResume,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Row(
      spacing: 12,
      children: [
        IconButton(
          tooltip: 'Discard recording',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.delete_outline, size: 24, color: p.textSecondary),
          onPressed: onDiscard,
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onPauseResume,
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                side: BorderSide(color: p.border),
              ),
              icon: Icon(
                paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 24,
                color: p.accent,
              ),
              label: Text(
                paused ? 'Resume' : 'Pause',
                style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: onStop,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(
                Icons.stop_rounded,
                size: 24,
                color: AppColor.white,
              ),
              label: Text(
                'Stop',
                style: AppTypography.bodyLarge.copyWith(color: AppColor.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
