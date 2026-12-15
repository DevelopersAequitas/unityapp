import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/app_config.dart';
import '../../../../core/services/living_app_config_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/living_rotating_banner.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../services/speed_networking_pip_service.dart';

class SpeedNetworkingWaitingView extends StatefulWidget {
  final bool isPaused;
  final String message;
  final VoidCallback onLeave;
  final VoidCallback? onOpenBlockedPeers;

  const SpeedNetworkingWaitingView({
    super.key,
    this.isPaused = false,
    required this.message,
    required this.onLeave,
    this.onOpenBlockedPeers,
  });

  @override
  State<SpeedNetworkingWaitingView> createState() =>
      _SpeedNetworkingWaitingViewState();
}

class _SpeedNetworkingWaitingViewState extends State<SpeedNetworkingWaitingView>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _rotateController;
  late final AnimationController _breathController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    LivingAppConfigService.instance.fetchConfig();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _breathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.white;

    final logoPath = AppConfig.isInitialized
        ? AppConfig.current.logoPath
        : 'assets/logo/peers_global_logo.png';

    final media = MediaQuery.sizeOf(context);
    final isMiniWindow = media.height < 500 || media.width < 320;

    if (isMiniWindow) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.primaryPink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Finding Next Peer...',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hold tight! Matchmaking is active',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColor.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: isDark ? AppColor.darkBgGradient : AppColor.lightBgGradient,
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableHeight = constraints.maxHeight;
                  final isCompact = availableHeight < 700;
                  final horizontalPadding = constraints.maxWidth < 360 ? 16.0 : 24.0;
                  final verticalPadding = isCompact ? 12.0 : 20.0;
                  final radarSize =
                      (availableHeight * 0.27).clamp(132.0, 190.0).toDouble();
                  final radarScale = radarSize / 190.0;

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: verticalPadding,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (availableHeight - verticalPadding * 2).clamp(
                          0.0,
                          double.infinity,
                        ).toDouble(),
                      ),
                      child: ResponsiveContainer(
                        maxWidth: 520,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(height: isCompact ? 4 : 8),

                            // Peers Global Branded Header Tag
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: borderColor, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: isDark ? 0.2 : 0.04,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedBuilder(
                                    animation: _breathController,
                                    builder: (context, _) {
                                      return Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColor.primaryPink,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColor.primaryPink.withValues(
                                                alpha:
                                                    0.4 + (_breathController.value * 0.5),
                                              ),
                                              blurRadius: 4 + (_breathController.value * 6),
                                              spreadRadius:
                                                  1 + (_breathController.value * 2),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: ShaderMask(
                                      shaderCallback: (bounds) =>
                                          AppColor.brandGradient.createShader(bounds),
                                      child: const Text(
                                        'PEERS GLOBAL • SPEED NETWORKING',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: AppColor.white,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: isCompact ? 14 : 22),

                            if (widget.isPaused) ...[
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.warning.withValues(
                                    alpha: isDark ? 0.16 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColor.warning.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.pause_circle_outline_rounded,
                                      size: 18,
                                      color: AppColor.warning,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Event paused by host — matchmaking will resume shortly',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            _StatusChip(
                              icon: Icons.radar_rounded,
                              label: 'Your status: Searching for a match',
                              color: AppColor.success,
                              isDark: isDark,
                            ),

                            SizedBox(height: isCompact ? 16 : 28),

                            // Animated Peers Global Radar & Logo Section
                            SizedBox(
                              width: radarSize,
                              height: radarSize,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  ...List.generate(3, (index) {
                                    return AnimatedBuilder(
                                      animation: _pulseController,
                                      builder: (context, _) {
                                        final waveOffset = index * 0.333;
                                        final progress =
                                            (_pulseController.value + waveOffset) % 1.0;
                                        final size =
                                            (80.0 + (progress * 105.0)) * radarScale;
                                        final opacity =
                                            (1.0 - progress).clamp(0.0, 1.0) * 0.45;

                                        return Container(
                                          width: size,
                                          height: size,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color:
                                                  (index % 2 == 0
                                                          ? AppColor.primaryPink
                                                          : AppColor.primaryBlue)
                                                      .withValues(alpha: opacity),
                                              width: 1.5,
                                            ),
                                            gradient: RadialGradient(
                                              colors: [
                                                (index % 2 == 0
                                                        ? AppColor.primaryPink
                                                        : AppColor.primaryBlue)
                                                    .withValues(alpha: opacity * 0.3),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }),
                                  AnimatedBuilder(
                                    animation: _rotateController,
                                    builder: (context, _) {
                                      return Transform.rotate(
                                        angle: _rotateController.value * 2 * math.pi,
                                        child: Container(
                                          width: 96 * radarScale,
                                          height: 96 * radarScale,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: SweepGradient(
                                              colors: [
                                                AppColor.primaryPink,
                                                AppColor.primaryBlue,
                                                AppColor.primaryPink.withValues(alpha: 0.1),
                                                Colors.transparent,
                                                AppColor.primaryPink,
                                              ],
                                              stops: const [0.0, 0.4, 0.7, 0.85, 1.0],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  AnimatedBuilder(
                                    animation: _breathController,
                                    builder: (context, _) {
                                      final scale = 0.97 + (_breathController.value * 0.06);
                                      return Transform.scale(
                                        scale: scale,
                                        child: Container(
                                          width: 82 * radarScale,
                                          height: 82 * radarScale,
                                          padding: EdgeInsets.all(14 * radarScale),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColor.white,
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColor.primaryPink.withValues(
                                                  alpha:
                                                      0.35 +
                                                      (_breathController.value * 0.2),
                                                ),
                                                blurRadius:
                                                    18 + (_breathController.value * 8),
                                                spreadRadius: 2,
                                                offset: const Offset(0, 4),
                                              ),
                                              BoxShadow(
                                                color: AppColor.primaryBlue.withValues(
                                                  alpha: 0.25,
                                                ),
                                                blurRadius: 15,
                                                spreadRadius: -2,
                                              ),
                                            ],
                                          ),
                                          child: Image.asset(logoPath, fit: BoxFit.contain),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: isCompact ? 14 : 22),

                            Text(
                              'Finding your next match',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                                color: textPrimary,
                                letterSpacing: -0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),

                            const SizedBox(height: 8),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                widget.message.isNotEmpty
                                    ? widget.message
                                    : "We're looking for an available peer so you can continue building meaningful connections.",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: textSecondary,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                            SizedBox(height: isCompact ? 12 : 18),

                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: LivingRotatingBanner(
                                placementKey:
                                    LivingPlacementKey.speedNetworkingWaitingFacts,
                              ),
                            ),

                            SizedBox(height: isCompact ? 12 : 20),

                            if (widget.onOpenBlockedPeers != null) ...[
                              TextButton.icon(
                                onPressed: widget.onOpenBlockedPeers,
                                icon: const Icon(
                                  Icons.block_outlined,
                                  size: 18,
                                  color: AppColor.error,
                                ),
                                label: Text(
                                  'Blocked Peers',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],

                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: widget.onLeave,
                                borderRadius: BorderRadius.circular(28),
                                child: Container(
                                  constraints: const BoxConstraints(minWidth: 230),
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0xFF3B4354)
                                          : const Color(0xFFCBD5E1),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.35 : 0.08,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: AppColor.primaryPink.withValues(
                                            alpha: 0.14,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.logout_rounded,
                                            color: AppColor.primaryPink,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Leave Waiting Room',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: textPrimary,
                                            letterSpacing: 0.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isCompact ? 12 : 20),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
