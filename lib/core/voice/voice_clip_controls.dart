import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';
import 'voice_player_cubit.dart';

/// The buttons under a clip's bar: speed, 10 seconds back, play or pause,
/// 10 seconds forward and remove. Each is at least 48 pixels.
class VoiceClipControls extends StatelessWidget {
  final VoicePlayerState state;
  final VoidCallback? onRemove;

  const VoiceClipControls({super.key, required this.state, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final cubit = context.read<VoicePlayerCubit>();
    final speed = state.speed == state.speed.roundToDouble()
        ? '${state.speed.round()}x'
        : '${state.speed}x';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 56,
          height: 48,
          child: TextButton(
            onPressed: cubit.cycleSpeed,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              speed,
              style: AppTypography.bodyLarge.copyWith(color: muted),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Back 10 seconds',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.replay_10, size: 28, color: muted),
          onPressed: () => cubit.skip(-VoicePlayerCubit.jump),
        ),
        SizedBox(
          width: 56,
          height: 56,
          child: state.isLoading
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColor.primaryBlue,
                  ),
                )
              : IconButton(
                  tooltip: state.isPlaying ? 'Pause' : 'Play',
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    state.isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_filled,
                    size: 48,
                    color: AppColor.primaryBlue,
                  ),
                  onPressed: cubit.toggle,
                ),
        ),
        IconButton(
          tooltip: 'Forward 10 seconds',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.forward_10, size: 28, color: muted),
          onPressed: () => cubit.skip(VoicePlayerCubit.jump),
        ),
        SizedBox(
          width: 56,
          height: 48,
          child: onRemove == null
              ? null
              : IconButton(
                  tooltip: 'Remove recording',
                  icon: Icon(Icons.delete_outline, size: 24, color: muted),
                  onPressed: onRemove,
                ),
        ),
      ],
    );
  }
}
