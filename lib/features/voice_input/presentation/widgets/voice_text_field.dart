import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_bloc.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';
import 'package:unity/features/voice_input/presentation/bloc/voice_input_event.dart';

class VoiceTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String fieldId;
  final String? hint;
  final bool required;
  final int maxLines;
  final TextInputType keyboardType;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;
  final VoiceInputMode mode;

  const VoiceTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.fieldId,
    this.hint,
    this.required = true,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.validator,
    this.mode = VoiceInputMode.chatGPT,
  });

  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState extends State<VoiceTextField> {
  late final ScrollController _scrollController;
  bool _isRecording = false;
  String _originalText = '';

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VoiceInputBloc, VoiceInputState>(
      listenWhen: (previous, current) {
        final isThis = current.activeFieldId == widget.fieldId;
        final wasThis = previous.activeFieldId == widget.fieldId;
        return isThis || (wasThis && current.status == VoiceInputStatus.initial);
      },
      listener: (context, state) {
        final isRecordingThis = (state.status == VoiceInputStatus.recording ||
                state.status == VoiceInputStatus.paused ||
                state.status == VoiceInputStatus.restarting) &&
            state.activeFieldId == widget.fieldId;

        if (isRecordingThis) {
          if (!_isRecording) {
            _isRecording = true;
            _originalText = widget.controller.text;
          }
          if (state.mode == VoiceInputMode.gemini) {
            final prefix = _originalText.isEmpty
                ? ""
                : (_originalText.endsWith(" ") || _originalText.endsWith("\n")
                    ? _originalText
                    : "$_originalText ");

            final newText = prefix + state.fullTranscription;

            if (widget.controller.text != newText) {
              widget.controller.text = newText;
              widget.controller.selection = TextSelection.fromPosition(
                TextPosition(offset: newText.length),
              );
              _scrollToEnd();
            }
          }
        } else if (_isRecording &&
            (state.status == VoiceInputStatus.success ||
                state.status == VoiceInputStatus.stopping ||
                state.status == VoiceInputStatus.failure) &&
            state.activeFieldId == widget.fieldId) {
          final prefix = _originalText.isEmpty
              ? ""
              : (_originalText.endsWith(" ") || _originalText.endsWith("\n")
                  ? _originalText
                  : "$_originalText ");
          final newText = prefix + state.fullTranscription;

          if (widget.controller.text != newText) {
            widget.controller.text = newText;
            widget.controller.selection = TextSelection.fromPosition(
              TextPosition(offset: newText.length),
            );
            _scrollToEnd();
          }

          if (state.status == VoiceInputStatus.success ||
              state.status == VoiceInputStatus.failure) {
            _isRecording = false;
          }
        } else if (_isRecording && state.status == VoiceInputStatus.initial) {
          // Discard session: Restore pre-recording original text
          widget.controller.text = _originalText;
          _isRecording = false;
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(widget.label, style: AppTypography.inputLabel),
              if (widget.required)
                Text(
                  ' *',
                  style: AppTypography.inputLabel.copyWith(
                    color: AppColor.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          BlocBuilder<VoiceInputBloc, VoiceInputState>(
            buildWhen: (previous, current) =>
                (previous.activeFieldId == widget.fieldId || current.activeFieldId == widget.fieldId) &&
                previous.status != current.status,
            builder: (context, state) {
              final isRecordingActive =
                  (state.status == VoiceInputStatus.recording ||
                      state.status == VoiceInputStatus.paused ||
                      state.status == VoiceInputStatus.restarting) &&
                      state.activeFieldId == widget.fieldId;

              return TextFormField(
                controller: widget.controller,
                scrollController: _scrollController,
                keyboardType: widget.keyboardType,
                maxLines: widget.maxLines,
                style: AppTypography.input.copyWith(fontSize: 14),
                decoration: _fieldDecoration(
                  widget.hint ?? widget.label,
                  prefixIcon: widget.prefixIcon,
                  isRecordingActive: isRecordingActive,
                ),
                validator: widget.validator ??
                    (widget.required
                        ? (v) => v == null || v.trim().isEmpty
                            ? 'Required'
                            : null
                        : null),
              );
            },
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(
    String hint, {
    IconData? prefixIcon,
    required bool isRecordingActive,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.inputHint.copyWith(fontSize: 13.5),
      isDense: true,
      prefixIcon: prefixIcon != null
          ? Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Icon(prefixIcon, color: AppColor.primary, size: 18),
            )
          : null,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: _buildMicButton(isRecordingActive),
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE4E9F2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE4E9F2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColor.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColor.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColor.error, width: 1.5),
      ),
    );
  }

  Widget _buildMicButton(bool isRecordingActive) {
    if (isRecordingActive) {
      return Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          color: AppColor.error,
          shape: BoxShape.circle,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: () {
            context.read<VoiceInputBloc>().add(StopRecordingEvent());
          },
          child: const Icon(
            Iconsax.stop,
            color: Colors.white,
            size: 13,
          ),
        ),
      )
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .scale(
            begin: const Offset(0.9, 0.9),
            end: const Offset(1.1, 1.1),
            duration: 600.ms,
          );
    }

    return IconButton(
      icon: const Icon(Iconsax.microphone_2, color: AppColor.primary, size: 19),
      onPressed: () {
        context.read<VoiceInputBloc>().add(
              StartRecordingEvent(
                fieldId: widget.fieldId,
                originalText: widget.controller.text,
                mode: widget.mode,
              ),
            );
      },
    );
  }
}
