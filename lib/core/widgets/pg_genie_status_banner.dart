import 'package:flutter/material.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';

/// Smooth Gemini-inspired status pill with the PG Genie avatar and subtle
/// animated shimmer/glow while PG Genie is analyzing or suggesting.
class PgGenieStatusBanner extends StatefulWidget {
  const PgGenieStatusBanner({
    super.key,
    required this.message,
    this.isAnimating = true,
  });

  final String message;
  final bool isAnimating;

  @override
  State<PgGenieStatusBanner> createState() => _PgGenieStatusBannerState();
}

class _PgGenieStatusBannerState extends State<PgGenieStatusBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PgGenieStatusBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnimating && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isAnimating && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final textColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final slide = -1.0 + (t * 3.0);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(1.3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.5),
              end: Alignment(slide + 0.8, 0.5),
              colors: [
                AppColor.primaryBlue.withValues(alpha: 0.35),
                AppColor.secondaryBlue.withValues(alpha: 0.65),
                AppColor.primaryPink.withValues(alpha: 0.4),
                AppColor.primaryBlue.withValues(alpha: 0.35),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColor.primaryBlue.withValues(
                  alpha: widget.isAnimating ? 0.14 : 0.06,
                ),
                blurRadius: widget.isAnimating ? 14 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12.7),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppColor.primaryBlue.withValues(alpha: isDark ? 0.14 : 0.06),
                  AppColor.primaryPink.withValues(alpha: isDark ? 0.08 : 0.03),
                ],
              ),
            ),
            child: child,
          ),
        );
      },
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppColor.primaryBlue.withValues(alpha: 0.2),
                  AppColor.primaryPink.withValues(alpha: 0.2),
                ],
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/pg_genie.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Align(
                key: ValueKey(widget.message),
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.message,
                  style: AppTypography.bodySmall.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          if (widget.isAnimating) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColor.primaryBlue,
                ),
              ),
            ),
          ] else
            const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: AppColor.primaryBlue,
            ),
        ],
      ),
    );
  }
}
