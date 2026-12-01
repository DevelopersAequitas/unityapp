import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

enum CountdownUrgencyState { normal, warning, critical, expired }

class SpeedNetworkingCallTopBar extends StatelessWidget {
  final int currentRound;
  final int totalRounds;
  final int secondsRemaining;
  final VoidCallback onLeave;
  final VoidCallback? onPip;
  final bool showExtendButton;
  final bool isExtending;
  final VoidCallback? onExtend;

  const SpeedNetworkingCallTopBar({
    super.key,
    required this.currentRound,
    required this.totalRounds,
    required this.secondsRemaining,
    required this.onLeave,
    this.onPip,
    this.showExtendButton = false,
    this.isExtending = false,
    this.onExtend,
  });

  static CountdownUrgencyState resolveUrgencyState(int secondsRemaining) {
    if (secondsRemaining <= 0) return CountdownUrgencyState.expired;
    if (secondsRemaining <= 10) return CountdownUrgencyState.critical;
    if (secondsRemaining <= 30) return CountdownUrgencyState.warning;
    return CountdownUrgencyState.normal;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColor.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Round $currentRound',
              style: const TextStyle(
                color: AppColor.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          RepaintBoundary(
            child: _SmartCountdownPill(
              secondsRemaining: secondsRemaining,
              showExtendButton: showExtendButton,
              isExtending: isExtending,
              onExtend: onExtend,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onPip != null) ...[
                IconButton(
                  onPressed: onPip,
                  tooltip: 'Minimize call',
                  icon: const Icon(
                    Icons.picture_in_picture_alt_rounded,
                    color: AppColor.white,
                    size: 20,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColor.black.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              IconButton(
                onPressed: onLeave,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColor.white,
                  size: 24,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: AppColor.black.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmartCountdownPill extends StatefulWidget {
  final int secondsRemaining;
  final bool showExtendButton;
  final bool isExtending;
  final VoidCallback? onExtend;

  const _SmartCountdownPill({
    required this.secondsRemaining,
    this.showExtendButton = false,
    this.isExtending = false,
    this.onExtend,
  });

  @override
  State<_SmartCountdownPill> createState() => _SmartCountdownPillState();
}

class _SmartCountdownPillState extends State<_SmartCountdownPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseCurve;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _pulseCurve = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    _syncAnimation(
      SpeedNetworkingCallTopBar.resolveUrgencyState(widget.secondsRemaining),
    );
  }

  @override
  void didUpdateWidget(covariant _SmartCountdownPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldUrgency = SpeedNetworkingCallTopBar.resolveUrgencyState(
      oldWidget.secondsRemaining,
    );
    final newUrgency = SpeedNetworkingCallTopBar.resolveUrgencyState(
      widget.secondsRemaining,
    );
    if (oldUrgency != newUrgency) {
      _syncAnimation(newUrgency);
    }
  }

  void _syncAnimation(CountdownUrgencyState urgency) {
    switch (urgency) {
      case CountdownUrgencyState.normal:
      case CountdownUrgencyState.expired:
        _pulseController.stop();
        _pulseController.value = 0.0;
        break;
      case CountdownUrgencyState.warning:
        _pulseController.duration = const Duration(milliseconds: 1100);
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
        break;
      case CountdownUrgencyState.critical:
        _pulseController.duration = const Duration(milliseconds: 650);
        _pulseController.repeat(reverse: true);
        break;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatTime(int totalSeconds) {
    final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    if (safeSeconds < 60) {
      return '${safeSeconds}s';
    }
    final m = safeSeconds ~/ 60;
    final s = safeSeconds % 60;
    final ss = s.toString().padLeft(2, '0');
    return '$m:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final urgency = SpeedNetworkingCallTopBar.resolveUrgencyState(
      widget.secondsRemaining,
    );
    final timeText = _formatTime(widget.secondsRemaining);

    if ((urgency == CountdownUrgencyState.normal &&
            !(widget.showExtendButton && widget.onExtend != null)) ||
        urgency == CountdownUrgencyState.expired) {
      return _buildStaticPill(urgency, timeText);
    }
    if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }

    return AnimatedBuilder(
      animation: _pulseCurve,
      builder: (context, _) {
        final t = _pulseCurve.value;
        final isCritical = urgency == CountdownUrgencyState.critical;

        final scale = isCritical ? 1.0 + (0.07 * t) : 1.0 + (0.03 * t);
        final horizontalPad = isCritical ? 16.0 : 14.0;
        final verticalPad = isCritical ? 7.0 : 6.0;

        final bgColor = isCritical
            ? const Color(0xFFD92D20).withValues(alpha: 0.94)
            : const Color(0xFF2C0B0E).withValues(alpha: 0.88);
        final borderColor = isCritical
            ? const Color(0xFFFF8A80).withValues(alpha: 0.8 + (0.2 * t))
            : AppColor.error.withValues(alpha: 0.45 + (0.4 * t));
        final contentColor = isCritical
            ? AppColor.white
            : const Color(0xFFFF6B6B);
        final shadowColor = isCritical
            ? const Color(0xFFEF4444).withValues(alpha: 0.45 + (0.25 * t))
            : AppColor.error.withValues(alpha: 0.25 + (0.2 * t));
        final blurRadius = isCritical ? 12.0 + (8.0 * t) : 6.0 + (4.0 * t);
        final spreadRadius = isCritical ? 1.0 + (2.0 * t) : 0.0;

        final isExtendMode = widget.showExtendButton && widget.onExtend != null;
        return Transform.scale(
          scale: isExtendMode ? (1.0 + (0.09 * t)) : scale,
          child: Opacity(
            opacity: isExtendMode ? (0.72 + (0.28 * t)) : 1.0,
            child: Container(
            key: const ValueKey('speed_call_countdown_pill'),
            padding: isExtendMode
                ? EdgeInsets.zero
                : EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: verticalPad,
                  ),
            decoration: isExtendMode
                ? null
                : BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: borderColor,
                      width: isCritical ? 1.5 : 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: blurRadius,
                        spreadRadius: spreadRadius,
                      ),
                    ],
                  ),
            child: (widget.showExtendButton && widget.onExtend != null)
                ? GestureDetector(
                    onTap: widget.isExtending ? null : widget.onExtend,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: widget.isExtending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Extend ($timeText)',
                                  key: const ValueKey(
                                    'speed_call_countdown_text',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: isCritical ? 21 : 19,
                        color: contentColor,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        timeText,
                        key: const ValueKey('speed_call_countdown_text'),
                        style: TextStyle(
                          color: contentColor,
                          fontSize: isCritical ? 20 : 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: isCritical ? 0.8 : 0.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStaticPill(CountdownUrgencyState urgency, String timeText) {
    final isExpired = urgency == CountdownUrgencyState.expired;
    final isExtendMode = widget.showExtendButton && widget.onExtend != null;
    return Container(
      key: const ValueKey('speed_call_countdown_pill'),
      padding: isExtendMode
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      decoration: isExtendMode
          ? null
          : BoxDecoration(
              color: isExpired
                  ? AppColor.black.withValues(alpha: 0.72)
                  : AppColor.black.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(24),
              border: isExpired
                  ? Border.all(
                      color: AppColor.white.withValues(alpha: 0.22),
                      width: 1,
                    )
                  : null,
            ),
      child: (widget.showExtendButton && widget.onExtend != null)
          ? GestureDetector(
              onTap: widget.isExtending ? null : widget.onExtend,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: AppColor.brandGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: widget.isExtending
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Extend ($timeText)',
                            key: const ValueKey('speed_call_countdown_text'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 20,
                  color: isExpired
                      ? AppColor.white.withValues(alpha: 0.72)
                      : AppColor.white,
                ),
                const SizedBox(width: 7),
                Text(
                  timeText,
                  key: const ValueKey('speed_call_countdown_text'),
                  style: TextStyle(
                    color: isExpired
                        ? AppColor.white.withValues(alpha: 0.72)
                        : AppColor.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
    );
  }
}
