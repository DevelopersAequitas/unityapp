import 'package:flutter/material.dart';
import '../theme/app_color.dart';

/// Round mic button. While recording it turns red, becomes a stop button and
/// sends out slow rings, so it feels like something important is being kept.
class VoiceRecordButton extends StatefulWidget {
  /// A clip is being made (also true while paused).
  final bool recording;
  final bool paused;
  final VoidCallback onTap;

  const VoiceRecordButton({
    super.key,
    required this.recording,
    required this.onTap,
    this.paused = false,
  });

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rings = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.recording && !widget.paused) _rings.repeat();
  }

  @override
  void didUpdateWidget(VoiceRecordButton old) {
    super.didUpdateWidget(old);
    final live = widget.recording && !widget.paused;
    if (live && !_rings.isAnimating) _rings.repeat();
    if (!live && _rings.isAnimating) _rings.reset();
  }

  @override
  void dispose() {
    _rings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.recording ? AppColor.error : AppColor.primaryBlue;
    return Semantics(
      button: true,
      label: widget.recording ? 'Stop recording' : 'Start recording',
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 120,
          height: 120,
          child: AnimatedBuilder(
            animation: _rings,
            builder: (context, child) => Stack(
              alignment: Alignment.center,
              children: [
                for (final offset in const [0.0, 0.5])
                  if (widget.recording && !widget.paused)
                    _ring(color, (_rings.value + offset) % 1),
                child!,
              ],
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                widget.recording ? Icons.stop_rounded : Icons.mic_none_outlined,
                size: 32,
                color: AppColor.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ring(Color color, double t) => Container(
    width: 72 + 48 * t,
    height: 72 + 48 * t,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: color.withValues(alpha: 0.5 * (1 - t)),
        width: 2,
      ),
    ),
  );
}
