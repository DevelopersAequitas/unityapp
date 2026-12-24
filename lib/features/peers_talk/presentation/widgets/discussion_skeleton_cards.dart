import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../discussion_colors.dart';

class DiscussionSkeletonCards extends StatelessWidget {
  const DiscussionSkeletonCards(this.pulse, {super.key});
  final Animation<double> pulse;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = DiscussionColors.of(context);
    final fill = palette.skeleton;
    Widget line(double width) => FractionallySizedBox(
      widthFactor: width,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    return Semantics(
      label: 'Loading GDs',
      liveRegion: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: pulse,
          builder: (_, child) {
            final x = pulse.value * 3.4 - 1.7;
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(x - .55, -.1),
                end: Alignment(x + .55, .1),
                colors: [
                  AppColor.transparent,
                  AppColor.white.withValues(alpha: dark ? .12 : .54),
                  AppColor.transparent,
                ],
              ).createShader(bounds),
              child: child,
            );
          },
          child: Column(
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.panel,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 24, backgroundColor: fill),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            line(.91),
                            const SizedBox(height: 12),
                            line(.62),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
