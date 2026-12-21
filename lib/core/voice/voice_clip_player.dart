import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';
import 'voice_clip_controls.dart';
import 'voice_format.dart';
import 'voice_player_cubit.dart';

/// A voice clip with all the controls: play and pause, a bar to drag to any
/// point, the time played and the length, 10 seconds back and forward, speed,
/// and remove.
class VoiceClipPlayer extends StatelessWidget {
  /// A web address or a path to a file on the device.
  final String source;

  /// The length when the player has not reported one yet.
  final int seconds;
  final VoidCallback? onRemove;

  const VoiceClipPlayer({
    super.key,
    required this.source,
    required this.seconds,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final muted = dark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    return BlocProvider(
      create: (_) => VoicePlayerCubit(source),
      child: BlocBuilder<VoicePlayerCubit, VoicePlayerState>(
        builder: (context, s) {
          final cubit = context.read<VoicePlayerCubit>();
          final total = s.duration > Duration.zero
              ? s.duration
              : Duration(seconds: seconds);
          final maxMs = total.inMilliseconds.clamp(1, 1 << 31).toDouble();
          final posMs = s.position.inMilliseconds.clamp(0, maxMs.toInt());
          return Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(
                      formatVoiceSeconds(s.position.inSeconds),
                      style: AppTypography.bodySmall.copyWith(color: text),
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        activeTrackColor: AppColor.primaryBlue,
                        inactiveTrackColor: muted.withValues(alpha: 0.2),
                        thumbColor: AppColor.primaryBlue,
                        overlayShape: SliderComponentShape.noOverlay,
                      ),
                      child: Slider(
                        value: posMs.toDouble(),
                        max: maxMs,
                        onChanged: (v) =>
                            cubit.scrub(Duration(milliseconds: v.round())),
                        onChangeEnd: (v) =>
                            cubit.seek(Duration(milliseconds: v.round())),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      formatVoiceSeconds(total.inSeconds),
                      textAlign: TextAlign.end,
                      style: AppTypography.bodySmall.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
              VoiceClipControls(state: s, onRemove: onRemove),
              if (s.hasError)
                Text(
                  'This recording could not be played. Tap play to try again.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.error,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
