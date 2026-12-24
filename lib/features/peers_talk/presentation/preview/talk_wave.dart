part of '../peers_talk.dart';

class _TalkWave extends StatefulWidget {
  const _TalkWave();
  @override
  State<_TalkWave> createState() => _TalkWaveState();
}

class _TalkWaveState extends State<_TalkWave>
    with SingleTickerProviderStateMixin {
  late final phase = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      phase.stop();
    } else if (!phase.isAnimating) {
      phase.repeat();
    }
  }

  @override
  void dispose() {
    phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox(
      width: 44,
      height: 36,
      child: AnimatedBuilder(
        animation: phase,
        builder: (_, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int i = 0; i < 6; i++)
              Container(
                width: 4,
                height:
                    5 +
                    (15 - (3 - i).abs() * 3) *
                        (1 + math.sin(phase.value * 2 * math.pi - i * .95)),
                decoration: BoxDecoration(
                  color: AppColor.success,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
