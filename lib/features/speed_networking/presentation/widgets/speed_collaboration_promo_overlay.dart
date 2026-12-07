import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../events/presentation/bloc/events_bloc.dart';
import '../../../events/presentation/bloc/events_event.dart';
import '../../../events/presentation/bloc/events_state.dart';
import '../../domain/entities/speed_networking_event_entity.dart';
import '../utils/speed_networking_event_mapper.dart';

class SpeedCollaborationPromoOverlay extends StatefulWidget {
  static bool hasShownInSession = false;

  static const String _prefsBox = 'promo_overlay_preferences';
  static const String _lastShownKey = 'speed_collab_promo_last_shown';

  /// The promo is shown at most once per calendar day, not on every cold
  /// start. Returns true and records today when it should be shown now.
  static Future<bool> claimDailySlot() async {
    try {
      final box = Hive.isBoxOpen(_prefsBox)
          ? Hive.box(_prefsBox)
          : await Hive.openBox(_prefsBox);
      final now = DateTime.now();
      final today = '${now.year}-${now.month}-${now.day}';
      if (box.get(_lastShownKey) == today) return false;
      await box.put(_lastShownKey, today);
      return true;
    } catch (_) {
      // Storage problems should never block the home screen.
      return true;
    }
  }

  const SpeedCollaborationPromoOverlay({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const SpeedCollaborationPromoOverlay(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  State<SpeedCollaborationPromoOverlay> createState() =>
      _SpeedCollaborationPromoOverlayState();
}

class _SpeedCollaborationPromoOverlayState
    extends State<SpeedCollaborationPromoOverlay> {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  List<SpeedNetworkingEventEntity> _upcomingEvents = [];
  bool _activeEventDone = false;
  bool _eventsBlocDone = false;
  Timer? _clockTimer;
  Timer? _loadTimeoutTimer;
  StreamSubscription<EventsState>? _eventsSub;

  bool get _isLoading =>
      _upcomingEvents.isEmpty && (!_activeEventDone || !_eventsBlocDone);

  SpeedNetworkingEventEntity? get _featuredEvent =>
      _upcomingEvents.isNotEmpty ? _upcomingEvents.first : null;

  @override
  void initState() {
    super.initState();
    _loadUpcomingEvents();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _upcomingEvents.isNotEmpty) {
        setState(() {});
      }
    });
    _loadTimeoutTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isLoading) {
        setState(() {
          _activeEventDone = true;
          _eventsBlocDone = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _loadTimeoutTimer?.cancel();
    _eventsSub?.cancel();
    super.dispose();
  }

  Future<void> _loadUpcomingEvents() async {
    EventsBloc? eventsBloc;
    try {
      eventsBloc = context.read<EventsBloc>();
      _syncFromEventsState(eventsBloc.state, markDoneIfSettled: true);
      _eventsSub = eventsBloc.stream.listen((state) {
        _syncFromEventsState(state, markDoneIfSettled: true);
      });

      final hasSnInBloc = eventsBloc.state.upcomingEvents.any(
        (e) => e.isSpeedNetworking && !e.isEnded,
      );
      if (eventsBloc.state.status == EventsStatus.initial || !hasSnInBloc) {
        eventsBloc.add(const FetchAllEventsEvent());
      }
    } catch (_) {
      _eventsBlocDone = true;
    }

    try {
      final active = await AppDependencies.instance
          .getActiveSpeedNetworkingEventUseCase()
          .timeout(const Duration(seconds: 4));
      if (!mounted) return;
      setState(() {
        _activeEventDone = true;
        if (active != null && !active.isEndedByTimeOrStatus) {
          _upcomingEvents = _mergeAndSortEvents([..._upcomingEvents, active]);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _activeEventDone = true);
    }
  }

  void _syncFromEventsState(
    EventsState state, {
    bool markDoneIfSettled = false,
  }) {
    if (!mounted) return;
    final blocEvents = state.upcomingEvents
        .where((e) => e.isSpeedNetworking && !e.isEnded)
        .map(speedNetworkingEventFromEventEntity)
        .toList();

    final isSettled =
        state.status == EventsStatus.success ||
        state.status == EventsStatus.failure;

    setState(() {
      if (markDoneIfSettled && isSettled) {
        _eventsBlocDone = true;
      }
      if (blocEvents.isNotEmpty) {
        _upcomingEvents = _mergeAndSortEvents([
          ..._upcomingEvents,
          ...blocEvents,
        ]);
      }
    });
  }

  List<SpeedNetworkingEventEntity> _mergeAndSortEvents(
    List<SpeedNetworkingEventEntity> input,
  ) {
    final byKey = <String, SpeedNetworkingEventEntity>{};
    for (final e in input) {
      if (e.isEndedByTimeOrStatus) continue;
      final key = e.id.trim().isNotEmpty
          ? e.id.trim()
          : '${e.title}_${e.scheduledStartTime}';
      final existing = byKey[key];
      if (existing == null) {
        byKey[key] = e;
      } else {
        byKey[key] = _preferRicherEvent(existing, e);
      }
    }

    final list = byKey.values.toList();
    list.sort((a, b) {
      final liveA = a.isStartedByTime && !a.isEndedByTimeOrStatus;
      final liveB = b.isStartedByTime && !b.isEndedByTimeOrStatus;
      if (liveA && !liveB) return -1;
      if (!liveA && liveB) return 1;

      final startA = a.startDateTime;
      final startB = b.startDateTime;
      if (startA != null && startB != null) {
        return startA.compareTo(startB);
      }
      if (startA != null) return -1;
      if (startB != null) return 1;
      return 0;
    });
    return list;
  }

  SpeedNetworkingEventEntity _preferRicherEvent(
    SpeedNetworkingEventEntity a,
    SpeedNetworkingEventEntity b,
  ) {
    final scoreA =
        (a.bannerUrl.isNotEmpty ? 2 : 0) +
        (a.description.isNotEmpty ? 1 : 0) +
        (a.isRegistered ? 2 : 0) +
        (a.startDateTime != null ? 2 : 0);
    final scoreB =
        (b.bannerUrl.isNotEmpty ? 2 : 0) +
        (b.description.isNotEmpty ? 1 : 0) +
        (b.isRegistered ? 2 : 0) +
        (b.startDateTime != null ? 2 : 0);
    return scoreB > scoreA ? b : a;
  }

  String _formatSchedule(SpeedNetworkingEventEntity event) {
    final start = event.startDateTime;
    if (start == null) {
      return event.formattedStartAt?.isNotEmpty == true
          ? event.formattedStartAt!
          : 'Weekly Event';
    }
    final month = _months[start.month - 1];
    final day = start.day;
    final startHour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final startMin = start.minute.toString().padLeft(2, '0');
    final startAmPm = start.hour >= 12 ? 'PM' : 'AM';
    return '$day $month, $startHour:$startMin $startAmPm';
  }

  String? _formatCountdown(SpeedNetworkingEventEntity event) {
    if (event.isStartedByTime && !event.isEndedByTimeOrStatus) {
      return 'LIVE NOW';
    }
    final start = event.startDateTime;
    if (start == null) return null;
    final diff = start.difference(DateTime.now());
    if (diff.isNegative) return null;
    if (diff.inDays >= 1) {
      return 'In ${diff.inDays}d ${diff.inHours % 24}h';
    }
    if (diff.inHours >= 1) {
      return 'In ${diff.inHours}h ${diff.inMinutes % 60}m';
    }
    if (diff.inMinutes >= 1) {
      return 'In ${diff.inMinutes}m';
    }
    return 'In ${diff.inSeconds.clamp(1, 59)}s';
  }

  void _openEvent(SpeedNetworkingEventEntity? event) {
    final nav = Navigator.of(context);
    nav.pop();
    if (event != null) {
      nav.pushNamed(
        AppRoutes.speedNetworkingEventDetails,
        arguments: {'eventId': event.id, 'event': event},
      );
    } else {
      nav.pushNamed(AppRoutes.speedNetworkingLobby);
    }
  }

  String _ctaLabel(SpeedNetworkingEventEntity? event, bool isLive) {
    if (event != null) {
      final isReady = event.isPaidEvent
          ? (event.isRegistered && event.userHasPaid)
          : event.isRegistered;
      if (isLive) {
        return isReady ? 'Join Live' : 'Register Now';
      }
      return isReady ? 'View Pass' : 'Register Now';
    }
    return 'Register Now';
  }

  String _sessionBadgeText(SpeedNetworkingEventEntity event, bool isLive) {
    final schedule = _formatSchedule(event);
    final countdown = _formatCountdown(event);
    if (isLive) {
      return 'LIVE NOW · $schedule';
    }
    if (countdown != null) {
      return 'NEXT EVENT · $schedule · $countdown';
    }
    return 'NEXT EVENT · $schedule';
  }

  @override
  Widget build(BuildContext context) {
    final featured = _featuredEvent;
    final isLive =
        featured != null &&
        featured.isStartedByTime &&
        !featured.isEndedByTimeOrStatus;

    final screenSize = MediaQuery.sizeOf(context);
    final isCompactHeight = screenSize.height < 700;
    final horizontalInset = screenSize.width < 360 ? 12.0 : 16.0;
    final ctaHeight = isCompactHeight ? 44.0 : 48.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6FC),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF8FAFF), Color(0xFFEBF1FC)],
            ),
          ),
          child: ResponsiveContainer(
            maxWidth: 520,
            child: Column(
              children: [
                // Clean top header bar with close button (never overlaps poster)
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalInset,
                      isCompactHeight ? 4 : 8,
                      horizontalInset,
                      isCompactHeight ? 4 : 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          shadowColor: Colors.black.withValues(alpha: 0.14),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Responsive, cleanly framed poster that scales for any aspect ratio
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalInset,
                      0,
                      horizontalInset,
                      isCompactHeight ? 10 : 14,
                    ),
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const posterAspectRatio = 576 / 842;
                          final maxW = constraints.maxWidth;
                          final maxH = constraints.maxHeight;
                          double cardW = maxW;
                          double cardH = cardW / posterAspectRatio;
                          if (cardH > maxH) {
                            cardH = maxH;
                            cardW = cardH * posterAspectRatio;
                          }

                          return GestureDetector(
                            onTap: () => _openEvent(featured),
                            child: Container(
                              width: cardW,
                              height: cardH,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF07277A,
                                    ).withValues(alpha: 0.14),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.asset(
                                  'assets/images/business_collaboration_day_promo.jpg',
                                  width: cardW,
                                  height: cardH,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Clean bottom CTA controls on light background (no blue container)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalInset,
                      0,
                      horizontalInset,
                      isCompactHeight ? 6 : 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (featured != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isLive
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isLive
                                    ? const Color(0xFFA7F3D0)
                                    : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: isLive
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF1D4ED8),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    _sessionBadgeText(featured, isLive),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: isLive
                                          ? const Color(0xFF047857)
                                          : const Color(0xFF1E3A8A),
                                      letterSpacing: 0.25,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompactHeight ? 8 : 10),
                        ],
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _openEvent(featured),
                            borderRadius: BorderRadius.circular(26),
                            child: Ink(
                              height: ctaHeight,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: AppColor.brandGradient,
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColor.primaryBlue.withValues(
                                      alpha: 0.28,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _ctaLabel(featured, isLive),
                                    style: AppTypography.titleMedium.copyWith(
                                      fontSize: isCompactHeight ? 15 : 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(80, 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Skip',
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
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
  }
}
