import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';

class RoomTitleWaveform extends StatefulWidget {
  const RoomTitleWaveform({super.key, this.color, this.isPlaying = true});

  /// White when not given, for dark backgrounds.
  final Color? color;

  /// Still while nobody is talking.
  final bool isPlaying;

  @override
  State<RoomTitleWaveform> createState() => _RoomTitleWaveformState();
}

class _RoomTitleWaveformState extends State<RoomTitleWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(RoomTitleWaveform old) {
    super.didUpdateWidget(old);
    if (old.isPlaying != widget.isPlaying) _sync();
  }

  void _sync() {
    if (!widget.isPlaying || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Audio waveform',
    child: SizedBox(
      key: const ValueKey('room-title-waveform'),
      width: 40,
      height: 44,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(5, (index) {
            final phase = _controller.value * 2 * math.pi - index * .85;
            final height = 10 + 30 * ((math.sin(phase) + 1) / 2);
            return Container(
              width: 4,
              height: height,
              decoration: BoxDecoration(
                color: widget.color ?? AppColor.white.withValues(alpha: .82),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ),
    ),
  );
}
