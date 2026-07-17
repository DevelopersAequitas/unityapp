import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_event.dart';
import 'recording_timer.dart';
import 'mic_animation.dart';

class RecordingOverlay extends StatelessWidget {
  const RecordingOverlay({super.key});

  String _getFieldName(String? fieldId) {
    if (fieldId == null) return 'field';
    switch (fieldId) {
      case 'entrepreneur':
        return 'Entrepreneur Journey';
      case 'business_desc':
        return 'Business Description';
      case 'challenge':
        return 'Biggest Challenge';
      case 'achievement':
        return 'Biggest Achievement';
      case 'impact':
        return 'Business Impact';
      case 'goals':
        return 'Future Goals';
      case 'advice':
        return 'Advice to Entrepreneurs';
      default:
        return fieldId
            .split('_')
            .map((w) => w.isNotEmpty
                ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
                : '')
            .join(' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceInputBloc, VoiceInputState>(
      builder: (context, state) {
        if (state.status != VoiceInputStatus.recording &&
            state.status != VoiceInputStatus.stopping &&
            state.status != VoiceInputStatus.paused &&
            state.status != VoiceInputStatus.restarting) {
          return const SizedBox.shrink();
        }

        final fieldLabel = _getFieldName(state.activeFieldId);

        final Widget child;
        if (state.mode == VoiceInputMode.chatGPT) {
          child = _buildChatGPTLayout(context, state, fieldLabel);
        } else {
          child = _buildGeminiLayout(context, state, fieldLabel);
        }

        return Align(
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
    );
  }

  Widget _buildChatGPTLayout(
    BuildContext context,
    VoiceInputState state,
    String fieldLabel,
  ) {
    final isPaused = state.status == VoiceInputStatus.paused;
    final isRestarting = state.status == VoiceInputStatus.restarting;
 
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 14,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
        border: const Border(
          top: BorderSide(color: AppColor.borderLight, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.borderMedium,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          // Heading label
          Text(
            isPaused 
                ? 'Recording Paused' 
                : (isRestarting ? 'Syncing speech engine...' : 'Recording $fieldLabel'),
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.secondary,
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
              letterSpacing: 0.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          // Pulse voice visualizer
          const MicAnimation(),
          const SizedBox(height: 12),
          // Duration
          const RecordingTimer(),
          const SizedBox(height: 20),
          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Cancel/Trash
              _buildControlBtn(
                icon: Iconsax.trash,
                label: 'Cancel',
                bgColor: AppColor.error.withValues(alpha: 0.1),
                iconColor: AppColor.error,
                onTap: () {
                  context.read<VoiceInputBloc>().add(CancelRecordingEvent());
                },
              ),
              // Play/Pause toggler
              _buildControlBtn(
                icon: isPaused ? Iconsax.play : Iconsax.pause,
                label: isPaused ? 'Resume' : 'Pause',
                bgColor: AppColor.primary,
                iconColor: Colors.white,
                isLarge: true,
                onTap: () {
                  if (isPaused) {
                    context.read<VoiceInputBloc>().add(ResumeRecordingEvent());
                  } else {
                    context.read<VoiceInputBloc>().add(PauseRecordingEvent());
                  }
                },
              ),
              // Finish/Checkmark
              _buildControlBtn(
                icon: Iconsax.tick_circle,
                label: 'Finish',
                bgColor: AppColor.success,
                iconColor: Colors.white,
                onTap: () {
                  context.read<VoiceInputBloc>().add(StopRecordingEvent());
                },
              ),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 250.ms)
        .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad);
  }

  Widget _buildGeminiLayout(
    BuildContext context,
    VoiceInputState state,
    String fieldLabel,
  ) {
    final isRestarting = state.status == VoiceInputStatus.restarting;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, -4),
          ),
        ],
        border: const Border(
          top: BorderSide(color: AppColor.borderLight, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header indicator
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.borderMedium,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          // Field identifier & Timer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Iconsax.microphone_2,
                      color: AppColor.primary,
                      size: 16,
                    )
                        .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                        )
                        .fade(duration: 800.ms),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isRestarting ? 'Syncing speech engine...' : 'Recording $fieldLabel...',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.secondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const RecordingTimer(),
            ],
          ),
          const SizedBox(height: 12),
          // Wave visualizer
          const MicAnimation(),
          const SizedBox(height: 16),
          // Control row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Discard Button
              _buildControlBtn(
                icon: Iconsax.trash,
                label: 'Cancel',
                bgColor: AppColor.error.withValues(alpha: 0.1),
                iconColor: AppColor.error,
                onTap: () {
                  context.read<VoiceInputBloc>().add(CancelRecordingEvent());
                },
              ),
              // Done / Stop Button
              _buildControlBtn(
                icon: Iconsax.tick_circle,
                label: 'Done',
                bgColor: AppColor.success,
                iconColor: Colors.white,
                isLarge: true,
                onTap: () {
                  context.read<VoiceInputBloc>().add(StopRecordingEvent());
                },
              ),
              // Restart/Wipe Button
              _buildControlBtn(
                icon: Iconsax.refresh,
                label: 'Restart',
                bgColor: Colors.orange.withValues(alpha: 0.1),
                iconColor: Colors.orange,
                onTap: () {
                  context.read<VoiceInputBloc>().add(RestartRecordingEvent());
                },
              ),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 250.ms)
        .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad);
  }

  Widget _buildControlBtn({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
    Color? labelColor,
    bool isLarge = false,
  }) {
    final size = isLarge ? 58.0 : 46.0;
    final iconSize = isLarge ? 26.0 : 20.0;
    final resolvedLabelColor = labelColor ?? AppColor.textSecondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              boxShadow: isLarge
                  ? [
                      BoxShadow(
                        color: AppColor.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: iconSize,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: resolvedLabelColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
