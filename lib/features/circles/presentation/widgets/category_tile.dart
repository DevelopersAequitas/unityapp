import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/circle_category_entity.dart';
import '../../domain/entities/circle_join_request_entity.dart';
import 'circle_icon_helper.dart';

class CategoryTile extends StatefulWidget {
  final CircleCategoryEntity category;
  final CircleJoinRequestEntity? joinRequest;
  final bool isJoined;
  final bool isHighlighted;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.category,
    this.joinRequest,
    this.isJoined = false,
    this.isHighlighted = false,
    required this.onTap,
  });

  @override
  State<CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<CategoryTile>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowAnimation;
  int _completedCycles = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.10)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.10, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 55,
      ),
    ]).animate(_pulseController);

    _glowAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 60,
      ),
    ]).animate(_pulseController);

    _pulseController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _completedCycles++;
        if (_completedCycles < 3 && mounted) {
          _pulseController.forward(from: 0.0);
        }
      }
    });

    if (widget.isHighlighted) {
      _triggerHighlight();
    }
  }

  void _triggerHighlight() {
    _completedCycles = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 600),
          alignment: 0.35,
          curve: Curves.easeInOutCubic,
        );
      } catch (_) {}
      _pulseController.forward(from: 0.0);
    });
  }

  @override
  void didUpdateWidget(CategoryTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
      _triggerHighlight();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = CircleIconHelper.getCategoryConfig(
      widget.category.name,
      widget.category.circleKey,
    );
    final accent = config.tintColor;

    final cardBg = isDark
        ? AppColor.darkSurface
        : Color.lerp(AppColor.white, accent, 0.04)!;
    final borderColor = isDark
        ? AppColor.darkBorder
        : accent.withValues(alpha: 0.16);

    final isMember = widget.isJoined ||
        (widget.joinRequest != null &&
            (widget.joinRequest!.isMember ||
                widget.joinRequest!.isApproved ||
                widget.joinRequest!.isPaid));
    final hasActiveReq = !isMember &&
        widget.joinRequest != null &&
        widget.joinRequest!.isActive;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glow = _glowAnimation.value;
        final pulseScale = _scaleAnimation.value;
        final effectiveScale = (_isPressed ? 0.94 : 1.0) * pulseScale;

        final Color effectiveBorderColor;
        final double effectiveBorderWidth;
        final List<BoxShadow>? effectiveShadow;

        if (glow > 0.01) {
          effectiveBorderColor = Color.lerp(
            borderColor,
            AppColor.primaryBlue,
            glow,
          )!;
          effectiveBorderWidth = 0.8 + (1.8 * glow);
          effectiveShadow = [
            BoxShadow(
              color: AppColor.primaryBlue.withValues(alpha: 0.35 * glow),
              blurRadius: 14 * glow,
              spreadRadius: 2.5 * glow,
            ),
          ];
        } else {
          effectiveBorderColor = isMember
              ? AppColor.success.withValues(alpha: 0.35)
              : borderColor;
          effectiveBorderWidth = isMember ? 1.0 : 0.8;
          effectiveShadow = null;
        }

        return Transform.scale(
          scale: effectiveScale,
          child: Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: effectiveBorderColor,
                width: effectiveBorderWidth,
              ),
              boxShadow: effectiveShadow,
            ),
            child: child,
          ),
        );
      },
      child: Material(
          color: AppColor.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E2433)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFE2E8F0)
                                    .withValues(alpha: 0.9),
                          ),
                        ),
                        child: Center(
                          child: config.buildIcon(size: 46, color: accent),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Center(
                          child: Text(
                            widget.category.name,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? AppColor.darkTextPrimary
                                  : AppColor.lightTextPrimary,
                              height: 1.2,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isMember)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(
                        color: AppColor.success,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 10,
                        color: AppColor.white,
                      ),
                    ),
                  )
                else if (hasActiveReq)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: widget.joinRequest!.isPaymentRequired
                            ? AppColor.warning
                            : AppColor.primaryBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.schedule_rounded,
                        size: 10,
                        color: AppColor.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
  }
}
