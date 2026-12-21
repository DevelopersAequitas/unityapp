import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// A red dot that swells and fades slowly while recording, and rests when
/// paused.
class MeetingPulseDot extends StatefulWidget {
  final bool isLive;

  const MeetingPulseDot({super.key, required this.isLive});

  @override
  State<MeetingPulseDot> createState() => _MeetingPulseDotState();
}

class _MeetingPulseDotState extends State<MeetingPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isLive) _pulse.repeat();
  }

  @override
  void didUpdateWidget(MeetingPulseDot old) {
    super.didUpdateWidget(old);
    if (widget.isLive && !_pulse.isAnimating) _pulse.repeat();
    if (!widget.isLive) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isLive
        ? AppColor.error
        : PlannerPalette.of(context).textDisabled;
    return SizedBox(
      width: 24,
      height: 24,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_pulse.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.isLive)
                Container(
                  width: 10 + 14 * t,
                  height: 10 + 14 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.3 * (1 - t)),
                  ),
                ),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
            ],
          );
        },
      ),
    );
  }
}
