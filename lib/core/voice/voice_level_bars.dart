import 'package:flutter/material.dart';
import '../theme/app_color.dart';
import 'voice_recorder_cubit.dart';

/// Live bars that rise and fall with the voice, newest on the right.
class VoiceLevelBars extends StatelessWidget {
  final List<double> levels;

  const VoiceLevelBars({super.key, required this.levels});

  static const double _height = 48;

  @override
  Widget build(BuildContext context) {
    // Pad on the left so the bars start flat and fill as the voice comes in.
    final padded = [
      for (var i = levels.length; i < VoiceRecorderCubit.levelCount; i++) 0.0,
      ...levels,
    ];
    return SizedBox(
      height: _height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final l in padded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 4,
                height: 4 + (_height - 4) * l,
                decoration: BoxDecoration(
                  color: AppColor.error.withValues(alpha: 0.4 + 0.6 * l),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
