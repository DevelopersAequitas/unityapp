import 'dart:async';
import 'package:flutter/material.dart';

import '../services/living_app_config_service.dart';
import '../theme/app_color.dart';

/// Reusable animated 1-line banner/pill driven by [LivingAppConfigService].
/// Automatically hides when disabled in the backend Admin Panel.
class LivingRotatingBanner extends StatefulWidget {
  final String placementKey;
  final Map<String, String> tokens;
  final bool centered;
  final EdgeInsetsGeometry margin;
  final void Function(LivingPromptItem item)? onTap;

  const LivingRotatingBanner({
    super.key,
    required this.placementKey,
    this.tokens = const {},
    this.centered = false,
    this.margin = EdgeInsets.zero,
    this.onTap,
  });

  @override
  State<LivingRotatingBanner> createState() => _LivingRotatingBannerState();
}

class _LivingRotatingBannerState extends State<LivingRotatingBanner> {
  Timer? _timer;
  int _index = 0;
  int _activeInterval = 0;
  int _activeCount = 0;
  bool _activeAnimate = true;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncTimer(LivingPlacementConfig? placement, int count) {
    final interval = placement?.rotateIntervalSeconds ?? 4;
    final animate = placement?.animate ?? true;
    final shouldRotate = placement != null && animate && count > 1;

    if (!shouldRotate) {
      _timer?.cancel();
      _timer = null;
      _activeInterval = 0;
      _activeCount = count;
      _activeAnimate = animate;
      return;
    }

    if (_timer != null &&
        _activeInterval == interval &&
        _activeCount == count &&
        _activeAnimate == animate) {
      return;
    }

    _timer?.cancel();
    _activeInterval = interval;
    _activeCount = count;
    _activeAnimate = animate;

    _timer = Timer.periodic(Duration(seconds: interval), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % count);
    });
  }

  IconData _resolveIcon(String? name) {
    switch (name) {
      case 'bolt':
        return Icons.bolt_rounded;
      case 'timer':
        return Icons.timer_outlined;
      case 'add_circle':
        return Icons.add_circle_outline_rounded;
      case 'skip_next':
        return Icons.skip_next_rounded;
      case 'person_add':
        return Icons.person_add_alt_1_outlined;
      case 'calendar':
        return Icons.calendar_month_outlined;
      case 'coffee':
        return Icons.coffee_outlined;
      case 'pip':
        return Icons.picture_in_picture_alt_rounded;
      case 'shield':
        return Icons.shield_outlined;
      case 'sparkles':
        return Icons.auto_awesome_rounded;
      case 'location':
        return Icons.location_on_outlined;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<LivingAppConfig>(
      valueListenable: LivingAppConfigService.instance.configNotifier,
      builder: (context, config, _) {
        final placement = config.placementFor(widget.placementKey);
        final items = placement?.activeItems ?? const <LivingPromptItem>[];
        _syncTimer(placement, items.length);

        if (placement == null || items.isEmpty) {
          return const SizedBox.shrink();
        }

        final safeIdx = _index % items.length;
        final item = items[safeIdx];
        final formattedText = item.formatText(widget.tokens);

        final bgColor = isDark
            ? AppColor.darkBackground
            : const Color(0xFFF4F7FF);
        final borderColor = isDark
            ? AppColor.darkBorder
            : AppColor.primaryBlue.withValues(alpha: 0.16);
        final textColor = isDark
            ? AppColor.darkTextPrimary
            : AppColor.lightTextPrimary;

        final content = Container(
          margin: widget.margin,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: AnimatedSwitcher(
            duration: placement.animate
                ? const Duration(milliseconds: 360)
                : Duration.zero,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.18),
                end: Offset.zero,
              ).animate(anim);
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: Row(
              key: ValueKey('${item.id}_$safeIdx'),
              mainAxisAlignment: widget.centered
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    _resolveIcon(item.icon),
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.badge != null && item.badge!.isNotEmpty)
                        Text(
                          item.badge!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: AppColor.primaryBlue,
                          ),
                        ),
                      Text(
                        formattedText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.ctaLabel != null && item.ctaLabel!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    item.ctaLabel!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );

        if (widget.onTap == null &&
            (item.ctaRoute == null || item.ctaRoute!.isEmpty)) {
          return content;
        }

        return GestureDetector(
          onTap: () {
            if (widget.onTap != null) {
              widget.onTap!(item);
            } else if (item.ctaRoute != null && item.ctaRoute!.isNotEmpty) {
              Navigator.of(context).pushNamed(item.ctaRoute!);
            }
          },
          child: content,
        );
      },
    );
  }
}
