import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/speed_networking_event_entity.dart';
import '../../services/speed_collaboration_live_notification_service.dart';

/// Sticky in-app LIVE bar shown at the top of the Home feed while a Speed
/// Collaboration event is actively running (and auto-hidden once the event ends
/// or while the user is already inside the Speed Networking call/lobby).
class SpeedCollaborationLiveBanner extends StatefulWidget {
  const SpeedCollaborationLiveBanner({super.key});

  @override
  State<SpeedCollaborationLiveBanner> createState() =>
      _SpeedCollaborationLiveBannerState();
}

class _SpeedCollaborationLiveBannerState
    extends State<SpeedCollaborationLiveBanner>
    with SingleTickerProviderStateMixin {
  Timer? _ticker;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final live = SpeedCollaborationLiveNotificationService
          .instance
          .currentLiveEvent;
      if (live == null) return;
      if (live.isEndedByTimeOrStatus) {
        SpeedCollaborationLiveNotificationService.instance
            .clearLiveStickyNotification();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _formatRemaining(DateTime? targetTime, {required bool isLive}) {
    if (targetTime == null) return isLive ? 'Live now' : 'Starts today';
    final diff = targetTime.difference(DateTime.now());
    if (diff <= Duration.zero) return isLive ? 'Ending soon' : 'Starting now';
    final hours = diff.inHours;
    final mins = diff.inMinutes.remainder(60);
    final secs = diff.inSeconds.remainder(60);
    if (hours > 0) {
      final timeStr =
          '${hours}h ${mins.toString().padLeft(2, '0')}m ${secs.toString().padLeft(2, '0')}s';
      return isLive ? '$timeStr left' : 'Starts in $timeStr';
    }
    final timeStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    return isLive ? '$timeStr left' : 'Starts in $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final service = SpeedCollaborationLiveNotificationService.instance;
    return ValueListenableBuilder<SpeedNetworkingEventEntity?>(
      valueListenable: service.liveEventNotifier,
      builder: (context, liveEvent, _) {
        if (liveEvent == null || liveEvent.isEndedByTimeOrStatus) {
          return const SizedBox.shrink();
        }
        return ValueListenableBuilder<bool>(
          valueListenable: service.isInsideSpeedCollabNotifier,
          builder: (context, isInside, _) {
            if (isInside) return const SizedBox.shrink();

            final isLive = liveEvent.isStartedByTime;
            final isRegistered = liveEvent.isRegistered;
            final title = liveEvent.title.trim().isNotEmpty
                ? liveEvent.title.trim()
                : 'Speed Networking';
            final countdownText = _formatRemaining(
              isLive ? liveEvent.endDateTime : liveEvent.startDateTime,
              isLive: isLive,
            );
            final statusLabel = isLive ? 'LIVE NOW' : 'TODAY';
            final isButtonDisabled = !isLive && isRegistered;

            return Container(
              margin: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              decoration: BoxDecoration(
                gradient: AppColor.brandGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primaryBlue.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => service.openLiveEvent(context, liveEvent.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        FadeTransition(
                          opacity: Tween<double>(begin: 0.35, end: 1.0)
                              .animate(_pulseController),
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: Color(0xFF34D399),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    statusLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.6,
                                      color: isLive
                                          ? const Color(0xFFA7F3D0)
                                          : Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '· $countdownText',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IgnorePointer(
                          ignoring: isButtonDisabled,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isButtonDisabled
                                  ? Colors.white.withValues(alpha: 0.22)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isButtonDisabled) ...[
                                  const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 13,
                                    color: Colors.white70,
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'Registered',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ] else ...[
                                  Text(
                                    isLive ? 'Join Now' : 'Register',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColor.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 13,
                                    color: AppColor.primaryBlue,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
