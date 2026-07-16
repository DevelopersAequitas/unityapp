import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';

class MicAnimation extends StatelessWidget {
  const MicAnimation({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceInputBloc, VoiceInputState>(
      buildWhen: (previous, current) =>
          previous.mode != current.mode || previous.status != current.status,
      builder: (context, state) {
        final isAnimating = state.status == VoiceInputStatus.recording;
        if (state.mode == VoiceInputMode.chatGPT) {
          return _buildChatGPTVisualizer(isAnimating: isAnimating);
        } else {
          return _buildGeminiVisualizer(isAnimating: isAnimating);
        }
      },
    );
  }

  Widget _buildGeminiVisualizer({required bool isAnimating}) {
    return Container(
      height: 50,
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(6, (index) {
          final delay = (index * 100).ms;
          final container = Container(
            width: 4,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(2),
            ),
          );
          if (!isAnimating) return container;
          return container
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scaleY(
                begin: 1.0,
                end: 3.5,
                duration: 450.ms,
                delay: delay,
                curve: Curves.easeInOut,
              );
        }),
      ),
    );
  }

  Widget _buildChatGPTVisualizer({required bool isAnimating}) {
    return Container(
      height: 140,
      width: 140,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer Pulse Ring 2
          if (isAnimating)
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.04),
                shape: BoxShape.circle,
                border: Border.all(color: AppColor.primary.withValues(alpha: 0.08), width: 1.5),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.35, 1.35), duration: 1800.ms, curve: Curves.easeOut)
                .fadeOut(duration: 1800.ms),

          // Outer Pulse Ring 1
          if (isAnimating)
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(color: AppColor.primary.withValues(alpha: 0.12), width: 1.5),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat())
                .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.25, 1.25), duration: 1800.ms, delay: 450.ms, curve: Curves.easeOut)
                .fadeOut(duration: 1800.ms),

          // Inner Pulse Orb background
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          )
              .animate(
                target: isAnimating ? 1.0 : 0.0,
                onPlay: isAnimating ? (controller) => controller.repeat(reverse: true) : null,
              )
              .scale(begin: const Offset(0.92, 0.92), end: const Offset(1.08, 1.08), duration: 1100.ms, curve: Curves.easeInOut),

          // Central Icon Core
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColor.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.25),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Iconsax.microphone,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
