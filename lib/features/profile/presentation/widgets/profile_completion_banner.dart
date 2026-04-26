import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileCompletionBanner extends StatelessWidget {
  final int completionPercentage;
  final double Function(double) scaleFor;
  final VoidCallback onCompletePressed;

  const ProfileCompletionBanner({
    super.key,
    required this.completionPercentage,
    required this.scaleFor,
    required this.onCompletePressed,
  });

  @override
  Widget build(BuildContext context) {
    final int pct = completionPercentage.clamp(0, 100);
    final radius = scaleFor(12);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: 2,
          ),
        ],
        border: Border.all(color: AppColor.primary.withOpacity(0.1), width: 1.5),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(12),
          vertical: scaleFor(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(scaleFor(8)),
              decoration: BoxDecoration(
                color: AppColor.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$pct%',
                style: AppTypography.caption.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: scaleFor(12),
                ),
              ),
            ),
            SizedBox(width: scaleFor(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Complete Your Profile',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textHeading,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Unlock full network potential',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(10)),
            _AnimatedPrimaryPillButton(
              label: 'Finish',
              minWidth: scaleFor(80),
              height: scaleFor(36),
              borderRadius: scaleFor(12),
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(12),
                vertical: scaleFor(8),
              ),
              onPressed: onCompletePressed,
            ).animate(
              onPlay: (controller) => controller.repeat(reverse: true),
            ).shimmer(
              duration: 1.5.seconds,
              color: Colors.white.withOpacity(0.4),
            ).scale(
              begin: const Offset(1.0, 1.0),
              end: const Offset(1.1, 1.1),
              duration: 800.ms,
              curve: Curves.easeInOut,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }
}

class _AnimatedPrimaryPillButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final double? minWidth;
  final double? height;
  final double borderRadius;
  final EdgeInsets padding;

  const _AnimatedPrimaryPillButton({
    required this.label,
    required this.onPressed,
    this.minWidth,
    this.height,
    required this.borderRadius,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<_AnimatedPrimaryPillButton> createState() =>
      _AnimatedPrimaryPillButtonState();
}

class _AnimatedPrimaryPillButtonState extends State<_AnimatedPrimaryPillButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onPressed,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          constraints: BoxConstraints(
            minWidth: widget.minWidth ?? 0,
            minHeight: widget.height ?? 0,
          ),
          decoration: BoxDecoration(
            color: AppColor.primary,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: AppColor.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: widget.padding,
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: AppTypography.button.copyWith(
              color: AppColor.textOnPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
