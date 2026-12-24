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
import 'home_speed_networking_card.dart';
import 'speed_networking_hourglass.dart';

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

  /// The newest title of each event, whichever source brought it.
  final Map<String, String> _latestTitles = {};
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
    if (sorted.isEmpty) return null;
    final event = sorted.first;
    return event.copyWith(title: _latestTitles[event.id]);
  }

  /// Remembers a title when a source brings a new or changed one. A source that
  /// repeats its old copy never replaces a newer title from another source.
  void _rememberTitles(
    Iterable<SpeedNetworkingEventEntity?> before,
    Iterable<SpeedNetworkingEventEntity?> now,
  ) {
    final known = {for (final e in before.nonNulls) e.id: e.title};
    for (final event in now.nonNulls) {
      if (event.title.trim().isNotEmpty && known[event.id] != event.title) {
        _latestTitles[event.id] = event.title;
      }
    }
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
    _rememberTitles(const [], [_serviceLiveEvent]);
    _liveServiceListener = () {
      if (!mounted) return;
      setState(() {
        final live = liveService.currentLiveEvent;
        _rememberTitles([_serviceLiveEvent], [live]);
        _serviceLiveEvent = live;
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
    _rememberTitles(_blocUpcomingEvents, mapped);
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
        _rememberTitles([_fetchedEvent], [event]);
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
      child: const SpeedNetworkingHourglass(),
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
                  color: const Color(0xFF6366F1)
                      .withValues(alpha: isDark ? 0.16 : 0.08),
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
    final oneLine = raw
        .replaceAll(RegExp(r'\\n|\s+'), ' ')
        .replaceAll(RegExp(r' {2,}'), ' ')
        .trim();
    return oneLine.replaceAll(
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

  Widget _buildHomeScheduleOrLiveCard(BuildContext context) {
    final event = _homeDisplayEvent;
    if (event == null || event.isEndedByTimeOrStatus) {
      return const SizedBox.shrink();
    }

    final isLive = event.isStartedByTime && !event.isEndedByTimeOrStatus;
    final isEventRegistered = event.isPaidEvent
        ? (event.isRegistered && event.userHasPaid)
        : event.isRegistered;
    final endTime = event.endDateTime;
    return HomeSpeedNetworkingCard(
      title: _displayTitle(event),
      isLive: isLive,
      isRegistered: isEventRegistered,
      statusText: isLive
          ? 'Live now'
          : (_formatUpcomingCountdown(event) ?? 'Upcoming'),
      detailText: isLive && endTime != null
          ? _formatLiveRemaining(endTime)
          : _formatSchedule(event),
      waitingAnimation: _buildBannerImage(width: 32, height: 32),
      onTap: () => _openEventDetails(context, event),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    if (widget.showUpcoming) {
      return _buildHomeScheduleOrLiveCard(context);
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
                      color: const Color(0xFF6366F1)
                          .withValues(alpha: 0.25 + (0.2 * v)),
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
