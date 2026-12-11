import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../speed_networking/domain/entities/speed_networking_event_entity.dart';
import '../../../speed_networking/presentation/utils/speed_networking_event_mapper.dart';
import '../../../speed_networking/services/speed_collaboration_live_notification_service.dart';
import '../bloc/events_bloc.dart';
import '../bloc/events_event.dart';
import '../bloc/events_state.dart';

class SpeedNetworkingBannerCard extends StatefulWidget {
  final String sectionTitle;
  final bool alwaysVisible;
  final bool showUpcoming;
  final Future<SpeedNetworkingEventEntity?> Function()?
  fetchActiveEventOverride;
  final Future<void> Function(
    BuildContext context,
    SpeedNetworkingEventEntity event,
  )?
  onJoinTapOverride;

  const SpeedNetworkingBannerCard({
    super.key,
    this.sectionTitle = '',
    this.alwaysVisible = false,
    this.showUpcoming = false,
    this.fetchActiveEventOverride,
    this.onJoinTapOverride,
  });

  @override
  State<SpeedNetworkingBannerCard> createState() =>
      SpeedNetworkingBannerCardState();
}

class SpeedNetworkingBannerCardState extends State<SpeedNetworkingBannerCard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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

  late final AnimationController _pulseController;
  SpeedNetworkingEventEntity? _fetchedEvent;
  List<SpeedNetworkingEventEntity> _blocUpcomingEvents = const [];
  SpeedNetworkingEventEntity? _serviceLiveEvent;
  bool _hasChecked = false;
  bool _isChecking = false;
  bool _lastIsLive = false;
  Timer? _clockTickTimer;
  StreamSubscription<PeerBusEvent>? _busSubscription;
  StreamSubscription<EventsState>? _eventsBlocSubscription;
  VoidCallback? _liveServiceListener;

  bool get _isLive {
    final e = _fetchedEvent;
    if (e == null) return false;
    return e.isStartedByTime && !e.isEndedByTimeOrStatus;
  }

  /// Picks the best Speed Networking event when [widget.showUpcoming] is true:
  /// LIVE event first, otherwise the earliest upcoming scheduled event.
  SpeedNetworkingEventEntity? get _homeDisplayEvent {
    final candidates = <SpeedNetworkingEventEntity>[
      if (_serviceLiveEvent != null) _serviceLiveEvent!,
      if (_fetchedEvent != null) _fetchedEvent!,
      ..._blocUpcomingEvents,
    ];
    final sorted = _mergeAndSortEvents(candidates);
    return sorted.isNotEmpty ? sorted.first : null;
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
        (a.startDateTime != null ? 2 : 0) +
        (a.endDateTime != null ? 1 : 0);
    final scoreB =
        (b.bannerUrl.isNotEmpty ? 2 : 0) +
        (b.description.isNotEmpty ? 1 : 0) +
        (b.isRegistered ? 2 : 0) +
        (b.startDateTime != null ? 2 : 0) +
        (b.endDateTime != null ? 1 : 0);
    return scoreB > scoreA ? b : a;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    if (widget.showUpcoming) {
      _initUpcomingSources();
    }

    checkActiveEvent();

    // Refresh when a Speed Networking registration, payment, join, or leave change occurs.
    _busSubscription = PeersEventBus.instance.stream.listen((event) {
      if (event is SpeedNetworkingEventChangedBusEvent && mounted) {
        checkActiveEvent(refreshEvents: widget.showUpcoming);
      }
    });

    // Local 1-second clock evaluator: updates countdowns in showUpcoming mode
    // and rebuilds when start_time or end_time crosses a live boundary.
    _clockTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (widget.showUpcoming) {
        final liveService = SpeedCollaborationLiveNotificationService.instance;
        final serviceLive = liveService.currentLiveEvent;
        if (serviceLive != null && serviceLive.isEndedByTimeOrStatus) {
          liveService.clearLiveStickyNotification();
        }

        final display = _homeDisplayEvent;
        if (display == null) {
          if (_blocUpcomingEvents.isNotEmpty ||
              _fetchedEvent != null ||
              _serviceLiveEvent != null) {
            setState(() {});
          }
          return;
        }
        if (display.isStartedByTime &&
            !display.isEndedByTimeOrStatus &&
            liveService.currentLiveEvent?.id != display.id) {
          liveService.updateBannerFromEvent(display);
        }
        setState(() {});
        return;
      }

      if (_fetchedEvent == null) return;
      final liveNow = _isLive;
      if (liveNow != _lastIsLive) {
        _lastIsLive = liveNow;
        setState(() {});
      }
    });
  }

  void _initUpcomingSources() {
    final liveService = SpeedCollaborationLiveNotificationService.instance;
    _serviceLiveEvent = liveService.currentLiveEvent;
    _liveServiceListener = () {
      if (!mounted) return;
      setState(() {
        _serviceLiveEvent = liveService.currentLiveEvent;
      });
    };
    liveService.liveEventNotifier.addListener(_liveServiceListener!);

    try {
      final eventsBloc = context.read<EventsBloc>();
      _syncFromEventsState(eventsBloc.state, triggerSetState: false);
      _eventsBlocSubscription = eventsBloc.stream.listen((state) {
        _syncFromEventsState(state, triggerSetState: true);
      });

      final hasUpcomingSn = eventsBloc.state.upcomingEvents.any(
        (e) => e.isSpeedNetworking && !e.isEnded,
      );
      if (eventsBloc.state.status == EventsStatus.initial || !hasUpcomingSn) {
        eventsBloc.add(const FetchAllEventsEvent());
      }
    } catch (_) {
      // EventsBloc may not be provided in isolated widget tests.
    }
  }

  void _syncFromEventsState(
    EventsState state, {
    required bool triggerSetState,
  }) {
    final mapped = state.upcomingEvents
        .where((e) => e.isSpeedNetworking && !e.isEnded)
        .map(speedNetworkingEventFromEventEntity)
        .toList();
    if (!triggerSetState) {
      _blocUpcomingEvents = mapped;
      return;
    }
    if (!mounted) return;
    setState(() {
      _blocUpcomingEvents = mapped;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      checkActiveEvent(refreshEvents: widget.showUpcoming);
    }
  }

  Future<void> checkActiveEvent({bool refreshEvents = false}) async {
    if (refreshEvents && widget.showUpcoming && mounted) {
      try {
        context.read<EventsBloc>().add(
          const FetchAllEventsEvent(isRefresh: true),
        );
      } catch (_) {}
    }

    if (_isChecking || !mounted) return;
    _isChecking = true;
    try {
      final event = widget.fetchActiveEventOverride != null
          ? await widget.fetchActiveEventOverride!()
          : await AppDependencies.instance
                .getActiveSpeedNetworkingEventUseCase()
                .timeout(const Duration(seconds: 4));
      if (!mounted) return;
      setState(() {
        _fetchedEvent = event;
        _hasChecked = true;
        _lastIsLive = _isLive;
      });
    } catch (_) {
      if (!mounted) return;
      if (!_hasChecked) {
        setState(() {
          _hasChecked = true;
        });
      }
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _openEventDetails(
    BuildContext context,
    SpeedNetworkingEventEntity event,
  ) async {
    if (widget.onJoinTapOverride != null) {
      await widget.onJoinTapOverride!(context, event);
    } else {
      await AppRouter.toSpeedNetworkingEventDetails(
        context,
        eventId: event.id,
        initialEvent: event,
      );
    }
    if (mounted) {
      checkActiveEvent(refreshEvents: widget.showUpcoming);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTickTimer?.cancel();
    _busSubscription?.cancel();
    _eventsBlocSubscription?.cancel();
    if (_liveServiceListener != null) {
      SpeedCollaborationLiveNotificationService.instance.liveEventNotifier
          .removeListener(_liveServiceListener!);
    }
    _pulseController.dispose();
    super.dispose();
  }

  Widget _buildBannerImage({double width = 48, double height = 48}) {
    return SizedBox(
      width: width,
      height: height,
      child: const _AnimatedSpeedNetworkingHourglass(),
    );
  }

  Widget _buildStatusPill({
    required bool isDark,
    required Color accent,
    required String label,
    Widget? leading,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 4)],
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: accent,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerCardShell({
    required bool isDark,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161924) : AppColor.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF6366F1).withValues(alpha: 0.35)
                    : const Color(0xFF6366F1).withValues(alpha: 0.22),
                width: 1.2,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark ? const Color(0xFF161924) : AppColor.white,
                  isDark ? const Color(0xFF201D33) : const Color(0xFFF5F3FF),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(
                    0xFF6366F1,
                  ).withValues(alpha: isDark ? 0.16 : 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  String _displayTitle(SpeedNetworkingEventEntity? event) {
    final raw = event?.title.trim() ?? '';
    if (raw.isEmpty) return 'Speed Networking';
    return raw.replaceAll(
      RegExp(r'speed[_\s-]*networking', caseSensitive: false),
      'Speed Networking',
    );
  }

  String _formatSchedule(SpeedNetworkingEventEntity event) {
    final start = event.startDateTime;
    if (start == null) {
      return event.formattedStartAt?.trim().isNotEmpty == true
          ? event.formattedStartAt!.trim()
          : 'Upcoming Session';
    }
    final month = _months[start.month - 1];
    final day = start.day;
    final hour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final min = start.minute.toString().padLeft(2, '0');
    final amPm = start.hour >= 12 ? 'PM' : 'AM';
    return '$day $month, $hour:$min $amPm';
  }

  String? _formatUpcomingCountdown(SpeedNetworkingEventEntity event) {
    final start = event.startDateTime;
    if (start == null) return null;
    final diff = start.difference(DateTime.now());
    if (diff.isNegative) return 'Starting soon';
    if (diff.inDays >= 1) {
      final remHours = diff.inHours % 24;
      return remHours > 0
          ? 'In ${diff.inDays}d ${remHours}h'
          : 'In ${diff.inDays}d';
    }
    if (diff.inHours >= 1) {
      final remMins = diff.inMinutes % 60;
      return remMins > 0
          ? 'In ${diff.inHours}h ${remMins}m'
          : 'In ${diff.inHours}h';
    }
    if (diff.inMinutes >= 1) {
      return 'In ${diff.inMinutes}m ${diff.inSeconds % 60}s';
    }
    return 'In ${diff.inSeconds}s';
  }

  String _formatLiveRemaining(DateTime? endTime) {
    if (endTime == null) return 'Live now';
    final diff = endTime.difference(DateTime.now());
    if (diff <= Duration.zero) return 'Ending soon';
    final hours = diff.inHours;
    final mins = diff.inMinutes.remainder(60);
    final secs = diff.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours}h ${mins.toString().padLeft(2, '0')}m left';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')} left';
  }

  Widget _buildHomeScheduleOrLiveCard(
    BuildContext context,
    bool isDark,
    Color textPrimary,
  ) {
    final event = _homeDisplayEvent;
    if (event == null || event.isEndedByTimeOrStatus) {
      return const SizedBox.shrink();
    }

    final isLive = event.isStartedByTime && !event.isEndedByTimeOrStatus;
    final isEventRegistered = event.isPaidEvent
        ? (event.isRegistered && event.userHasPaid)
        : event.isRegistered;
    final title = _displayTitle(event);

    if (isLive) {
      final remainingText = _formatLiveRemaining(event.endDateTime);
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppColor.brandGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColor.primaryBlue.withValues(alpha: 0.24),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openEventDetails(context, event),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    FadeTransition(
                      opacity: Tween<double>(
                        begin: 0.35,
                        end: 1.0,
                      ).animate(_pulseController),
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
                              const Text(
                                'LIVE NOW',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.6,
                                  color: Color(0xFFA7F3D0),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '· $remainingText',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isEventRegistered ? 'Join Now' : 'Join',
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Scheduled / Upcoming Speed Networking card shown persistently at top of Home
    final scheduleText = _formatSchedule(event);
    final countdown = _formatUpcomingCountdown(event);
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openEventDetails(context, event),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? AppColor.primaryBlue.withValues(alpha: 0.38)
                    : AppColor.primaryBlue.withValues(alpha: 0.22),
                width: 1.1,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF161B29), Color(0xFF1F1B2E)]
                    : const [Color(0xFFFFFFFF), Color(0xFFF3F6FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primaryBlue.withValues(
                    alpha: isDark ? 0.14 : 0.08,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                _buildBannerImage(width: 44, height: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (countdown != null)
                        Text(
                          countdown,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColor.primaryPink,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                          letterSpacing: -0.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 11.5,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              isEventRegistered
                                  ? '$scheduleText · Registered'
                                  : scheduleText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryBlue.withValues(alpha: 0.24),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isEventRegistered ? 'View' : 'Register',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          letterSpacing: 0.15,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    if (widget.showUpcoming) {
      return _buildHomeScheduleOrLiveCard(context, isDark, textPrimary);
    }

    if (!_hasChecked || !_isLive) {
      if (!widget.alwaysVisible) {
        return const SizedBox.shrink();
      }
      return _buildAlwaysVisibleCard(context, isDark, textPrimary);
    }

    final event = _fetchedEvent!;
    final isEventRegistered = event.isPaidEvent
        ? (event.isRegistered && event.userHasPaid)
        : event.isRegistered;

    return _buildBannerCardShell(
      isDark: isDark,
      onTap: () => _openEventDetails(context, event),
      child: Row(
        children: [
          _buildBannerImage(),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildStatusPill(
                  isDark: isDark,
                  accent: const Color(0xFF10B981),
                  label: 'LIVE NOW',
                  leading: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.title.isNotEmpty
                      ? event.title.replaceAll(
                          RegExp(
                            r'speed[_\s-]*networking',
                            caseSensitive: false,
                          ),
                          'Speed Networking',
                        )
                      : 'Speed Networking',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final v = _pulseController.value;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFF6366F1,
                      ).withValues(alpha: 0.25 + (0.2 * v)),
                      blurRadius: 6 + (4 * v),
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isEventRegistered ? 'Join' : 'Register',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAlwaysVisibleCard(
    BuildContext context,
    bool isDark,
    Color textPrimary,
  ) {
    final event = _fetchedEvent;
    final isEventRegistered =
        event != null &&
        (event.isPaidEvent
            ? (event.isRegistered && event.userHasPaid)
            : event.isRegistered);
    return _buildBannerCardShell(
      isDark: isDark,
      onTap: () async {
        if (event != null) {
          await _openEventDetails(context, event);
          return;
        }
        await Navigator.pushNamed(context, AppRoutes.speedNetworkingLobby);
        if (mounted) {
          checkActiveEvent();
        }
      },
      child: Row(
        children: [
          _buildBannerImage(width: 46, height: 46),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildStatusPill(
                  isDark: isDark,
                  accent: const Color(0xFF6366F1),
                  label: 'SPEED NETWORKING',
                  leading: const Icon(
                    Icons.bolt_rounded,
                    size: 9.5,
                    color: Color(0xFF6366F1),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event?.title.isNotEmpty == true
                      ? event!.title.replaceAll(
                          RegExp(
                            r'speed[_\s-]*networking',
                            caseSensitive: false,
                          ),
                          'Speed Networking',
                        )
                      : 'Speed Networking',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.35),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isEventRegistered ? 'Join' : 'Register',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 13,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedSpeedNetworkingHourglass extends StatefulWidget {
  const _AnimatedSpeedNetworkingHourglass();

  @override
  State<_AnimatedSpeedNetworkingHourglass> createState() =>
      _AnimatedSpeedNetworkingHourglassState();
}

class _AnimatedSpeedNetworkingHourglassState
    extends State<_AnimatedSpeedNetworkingHourglass>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _SpeedNetworkingHourglassPainter(_controller.value),
        ),
      ),
    );
  }
}

class _SpeedNetworkingHourglassPainter extends CustomPainter {
  const _SpeedNetworkingHourglassPainter(this.progress);

  final double progress;

  static const Color _frameColor = Color(0xFF1D4ED8);
  static const Color _glassColor = Color(0xFFEFF6FF);
  static const Color _sandColor = Color(0xFFE11D48);

  @override
  void paint(Canvas canvas, Size size) {
    final phase = _phaseAt(progress);
    final scaleX = size.width / 100;
    final scaleY = size.height / 100;

    canvas.save();
    canvas.scale(scaleX, scaleY);
    canvas.translate(50, 50);
    canvas.rotate(phase.rotation);
    canvas.translate(-50, -50);

    final capPaint = Paint()
      ..color = _frameColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 10, 56, 9),
        const Radius.circular(3),
      ),
      capPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 81, 56, 9),
        const Radius.circular(3),
      ),
      capPaint,
    );

    final body = _bodyPath();
    canvas.drawPath(
      body,
      Paint()
        ..color = _glassColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    canvas.save();
    canvas.clipPath(body);
    _drawUpperSand(canvas, phase.upperSand);
    _drawLowerSand(canvas, phase.lowerSand);
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..color = _frameColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
    canvas.restore();

    if (phase.isPouring) {
      final streamPaint = Paint()
        ..color = _sandColor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.46),
        Offset(size.width * 0.5, size.height * 0.56),
        streamPaint,
      );

      for (var index = 0; index < 3; index++) {
        final fall = (phase.pourProgress * 2 + index * 0.34) % 1;
        final y = size.height * (0.46 + fall * 0.10);
        canvas.drawCircle(
          Offset(size.width * 0.5, y),
          size.shortestSide * (index == 1 ? 0.035 : 0.045),
          Paint()
            ..color = _sandColor
            ..isAntiAlias = true,
        );
      }
    }
  }

  static Path _bodyPath() {
    return Path()
      ..moveTo(30, 19)
      ..lineTo(30, 28)
      ..quadraticBezierTo(30, 42, 50, 50)
      ..quadraticBezierTo(30, 58, 30, 72)
      ..lineTo(30, 81)
      ..lineTo(70, 81)
      ..lineTo(70, 72)
      ..quadraticBezierTo(70, 58, 50, 50)
      ..quadraticBezierTo(70, 42, 70, 28)
      ..lineTo(70, 19)
      ..close();
  }

  void _drawUpperSand(Canvas canvas, double amount) {
    if (amount <= 0) return;
    final level = 47 - 28 * amount;
    final side = 20 * (level - 19) / 31;
    final left = 50 - side;
    final right = 50 + side;
    final sand = Path()
      ..moveTo(left, level)
      ..lineTo(right, level)
      ..lineTo(50, 50)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..color = _sandColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  void _drawLowerSand(Canvas canvas, double amount) {
    if (amount <= 0) return;
    final level = 81 - 31 * amount;
    final side = 20 * (level - 50) / 31;
    final sand = Path()
      ..moveTo(50 - side, level)
      ..lineTo(50 + side, level)
      ..lineTo(70, 81)
      ..lineTo(30, 81)
      ..close();
    canvas.drawPath(
      sand,
      Paint()
        ..color = _sandColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  _HourglassPhase _phaseAt(double value) {
    if (value < 0.42) {
      final pour = value / 0.42;
      return _HourglassPhase(
        upperSand: 1 - pour,
        lowerSand: pour,
        rotation: 0,
        isPouring: true,
        pourProgress: pour,
      );
    }
    if (value < 0.50) {
      final flip = Curves.easeInOut.transform((value - 0.42) / 0.08);
      return _HourglassPhase(
        upperSand: 0,
        lowerSand: 1,
        rotation: flip * 3.141592653589793,
        isPouring: false,
        pourProgress: 0,
      );
    }
    if (value < 0.92) {
      final pour = (value - 0.50) / 0.42;
      return _HourglassPhase(
        upperSand: pour,
        lowerSand: 1 - pour,
        rotation: 3.141592653589793,
        isPouring: true,
        pourProgress: pour,
      );
    }
    final flip = Curves.easeInOut.transform((value - 0.92) / 0.08);
    return _HourglassPhase(
      upperSand: 1,
      lowerSand: 0,
      rotation: 3.141592653589793 + flip * 3.141592653589793,
      isPouring: false,
      pourProgress: 0,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeedNetworkingHourglassPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HourglassPhase {
  const _HourglassPhase({
    required this.upperSand,
    required this.lowerSand,
    required this.rotation,
    required this.isPouring,
    required this.pourProgress,
  });

  final double upperSand;
  final double lowerSand;
  final double rotation;
  final bool isPouring;
  final double pourProgress;
}
