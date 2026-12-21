import 'package:flutter/material.dart';
import '../../../../core/voice/voice_recorder_cubit.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// A calm row of soft bars that rise and settle with the voice, newest on the
/// right. Each bar eases to its height, so the movement stays smooth. When
/// the recording is paused the bars rest flat and grey.
class MeetingWaveform extends StatelessWidget {
  final List<double> levels;
  final bool isLive;

  const MeetingWaveform({super.key, required this.levels, this.isLive = true});

  static const double _height = 56;
  static const double _rest = 4;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    // Pad on the left so the bars start flat and fill as the voice comes in.
    final padded = [
      for (var i = levels.length; i < VoiceRecorderCubit.levelCount; i++) 0.0,
      ...levels,
    ];
    return ExcludeSemantics(
      child: SizedBox(
        height: _height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (final l in padded)
              Expanded(
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 3,
                    height: isLive ? _rest + (_height - _rest) * l : _rest,
                    decoration: BoxDecoration(
                      color: isLive
                          ? p.accent.withValues(alpha: 0.35 + 0.65 * l)
                          : p.textDisabled,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
