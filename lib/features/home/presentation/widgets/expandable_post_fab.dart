import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:visibility_detector/visibility_detector.dart';

class ExpandablePostFAB extends StatefulWidget {
  final VoidCallback onTap;

  const ExpandablePostFAB({super.key, required this.onTap});

  @override
  State<ExpandablePostFAB> createState() => _ExpandablePostFABState();
}

class _ExpandablePostFABState extends State<ExpandablePostFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  bool _isAnimating = false;
  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
      ),
    );
  }

  void _triggerAutoAnimate() async {
    if (_isAnimating) return;
    _isAnimating = true;

    // Small delay to ensure smooth transition
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // Expand
    await _controller.forward();

    // Wait for 2 seconds
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    // Collapse
    await _controller.reverse();
    _isAnimating = false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: const Key('expandable_post_fab_key'),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0.8) {
          if (!_hasAnimated) {
            _hasAnimated = true;
            _triggerAutoAnimate();
          }
        } else if (info.visibleFraction == 0) {
          // Reset the flag when the tab is switched and widget is no longer visible
          _hasAnimated = false;
        }
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final screenWidth = MediaQuery.sizeOf(context).width;
          final expandedWidth = (screenWidth - 32).clamp(56.0, 360.0);
          final currentWidth =
              54.0 + (expandedWidth - 56.0) * _controller.value;

          return Tooltip(
            message: 'Create Post',
            child: GestureDetector(
              onTap: widget.onTap,
              child: Container(
                height: 56,
                width: currentWidth,
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AppColor.buttonbackgroundcolor.withValues(
                        alpha: 0.3,
                      ),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(width: 16),
                    const Icon(Iconsax.add, color: Colors.white, size: 24),
                    if (_controller.value > 0.4) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Opacity(
                          opacity: _opacityAnimation.value,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "What can you share with peers today?",
                              style: AppTypography.bodyMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
