import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import 'discussion_skeleton_cards.dart';

/// Covers the screen while something is on its way, and says what.
class DiscussionBusyOverlay extends StatelessWidget {
  const DiscussionBusyOverlay(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AbsorbPointer(
      child: ColoredBox(
        color: AppColor.black.withValues(alpha: .4),
        child: Center(
          child: Semantics(
            label: label,
            liveRegion: true,
            excludeSemantics: true,
            child: Material(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DiscussionLoader(),
                    const SizedBox(height: 16),
                    Text(
                      label,
                      style: AppTypography.bodyLarge.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DiscussionProgress extends StatelessWidget {
  const DiscussionProgress(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: label,
      liveRegion: true,
      child: const DiscussionLoader(),
    ),
  );
}

class DiscussionLoader extends StatefulWidget {
  const DiscussionLoader({super.key, this.cards = false});
  final bool cards;
  @override
  State<DiscussionLoader> createState() => _DiscussionLoaderState();
}

class _DiscussionLoaderState extends State<DiscussionLoader>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.cards ? 1450 : 950),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
    } else if (!pulse.isAnimating) {
      pulse.repeat();
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.cards
      ? DiscussionSkeletonCards(pulse)
      : RepaintBoundary(
          child: SizedBox(
            height: 40,
            child: AnimatedBuilder(
              animation: pulse,
              builder: (_, child) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < 7; i++)
                    Container(
                      width: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height:
                          8 +
                          (28 - 7 * (i - 3).abs()) *
                              (.65 +
                                  .35 *
                                      math.cos(
                                        pulse.value * 2 * math.pi -
                                            (i - 3) * .85,
                                      )),
                      decoration: BoxDecoration(
                        color: AppColor.primaryBlue,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
}
