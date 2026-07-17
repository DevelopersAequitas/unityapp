import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';

import 'package:unity/theme/color/app_color.dart';

class RecordingTimer extends StatelessWidget {
  const RecordingTimer({super.key});

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceInputBloc, VoiceInputState>(
      buildWhen: (previous, current) =>
          previous.durationSeconds != current.durationSeconds,
      builder: (context, state) {
        return Text(
          _formatDuration(state.durationSeconds),
          style: const TextStyle(
            color: AppColor.secondary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}
