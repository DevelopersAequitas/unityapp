import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/peer_meeting_form_screen.dart';
import '../../domain/entities/meeting.dart';
import '../bloc/meeting_bloc.dart';
import '../bloc/meeting_event.dart';
import '../bloc/meeting_state.dart';
import 'schedule_meeting_form_screen.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';


class MeetingScheduleScreen extends StatefulWidget {
  final int initialTab;
  const MeetingScheduleScreen({super.key, this.initialTab = 0});

  @override
  State<MeetingScheduleScreen> createState() => _MeetingScheduleScreenState();
}

class _MeetingScheduleScreenState extends State<MeetingScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, bool> _expandedMeetings = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _loadAll();
  }

  void _loadAll() {
    context.read<MeetingBloc>().add(const FetchSentMeetingsEvent(page: 1));
    context.read<MeetingBloc>().add(const FetchPendingMeetingsEvent(page: 1));
    context.read<MeetingBloc>().add(FetchMeetingHistoryEvent());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        title: Text('Meeting Schedule', style: AppTypography.title.bold),
      ),
      // FAB: Schedule a new meeting → POST /p2p-meeting-requests
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ScheduleMeetingFormScreen(),
            ),
          ).then((scheduled) {
            if (scheduled == true) {
              _loadAll();
            }
          });
        },
        backgroundColor: AppColor.buttonbackgroundcolor,
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Schedule Meeting',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: BlocConsumer<MeetingBloc, MeetingState>(
        listener: (context, state) {
          if (state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.successMessage!)),
            );
            _loadAll();
          } else if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColor.error,
              ),
            );
          }
        },
        builder: (context, state) {
          final sentCount = state.sentMeetings.length;
          final pendingCount = state.pendingMeetings.length;
          final historyCount = state.historyMeetings.length;

          if (AccessControlService.isFreePeer) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 64,
                      color: AppColor.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Premium Feature',
                      style: AppTypography.h3.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upgrade to premium to view scheduled meetings.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(context, SubscriptionScreen.route());
                      },
                      child: const Text('Upgrade Now'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Material(
                color: Colors.white,
                elevation: 1,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColor.primary,
                  unselectedLabelColor: AppColor.textSecondary,
                  indicatorColor: AppColor.primary,
                  indicatorWeight: 3,
                  tabs: [
                    _buildTab('Sent', Icons.send, sentCount, isPending: false),
                    _buildTab(
                      'Received',
                      Icons.mail_outline,
                      pendingCount,
                      isPending: true,
                    ),
                    _buildTab('History', Icons.history, historyCount, isPending: false),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MeetingList(
                      type: 'sent',
                      onAction: _loadAll,
                      expandedMap: _expandedMeetings,
                    ),
                    _MeetingList(
                      type: 'received',
                      onAction: _loadAll,
                      expandedMap: _expandedMeetings,
                    ),
                    _MeetingList(
                      type: 'history',
                      onAction: _loadAll,
                      expandedMap: _expandedMeetings,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTab(
    String title,
    IconData icon,
    int count, {
    required bool isPending,
  }) {
    return Tab(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: isPending
                    ? const Color(0xFFEF4444)
                    : AppColor.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  color: isPending ? Colors.white : AppColor.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MeetingList extends StatefulWidget {
  final String type;
  final VoidCallback onAction;
  final Map<String, bool> expandedMap;

  const _MeetingList({
    required this.type,
    required this.onAction,
    required this.expandedMap,
  });

  @override
  State<_MeetingList> createState() => _MeetingListState();
}

class _MeetingListState extends State<_MeetingList> {
  final ScrollController _scrollController = ScrollController();
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final bloc = context.read<MeetingBloc>();
      final state = bloc.state;

      if (widget.type == 'sent' && state.hasMoreSent && !state.isSentLoading) {
        _page++;
        bloc.add(FetchSentMeetingsEvent(page: _page));
      } else if (widget.type == 'received' &&
          state.hasMorePending &&
          !state.isPendingLoading) {
        _page++;
        bloc.add(FetchPendingMeetingsEvent(page: _page));
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MeetingBloc, MeetingState>(
      builder: (context, state) {
        List<Meeting> meetings = [];
        bool isLoading = false;

        if (widget.type == 'sent') {
          meetings = state.sentMeetings;
          isLoading = state.isSentLoading;
        } else if (widget.type == 'received') {
          meetings = state.pendingMeetings;
          isLoading = state.isPendingLoading;
        } else {
          meetings = state.historyMeetings;
          isLoading = state.isHistoryLoading;
        }

        if (isLoading && meetings.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.error != null && meetings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: AppColor.error,
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(state.error!, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: widget.onAction,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (meetings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 64,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text('No meetings found', style: AppTypography.titleSmall),
                const SizedBox(height: 8),
                Text(
                  'Try refreshing or check back later',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            _page = 1;
            widget.onAction();
          },
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: meetings.length + (isLoading ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == meetings.length) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }

              final meeting = meetings[index];
              return _MeetingCard(
                meeting: meeting,
                // In history tab, we might need to check if we were requester or invitee
                // For simplicity, we assume 'sent' if we see the 'status' being handled this way
                isSent:
                    widget.type == 'sent' ||
                    (widget.type == 'history' && meeting.isAccepted),
                showActions:
                    widget.type == 'received' && meeting.status == 'pending',
                expanded: widget.expandedMap[meeting.id] ?? false,
                onToggle: (val) =>
                    setState(() => widget.expandedMap[meeting.id] = val),
              );
            },
          ),
        );
      },
    );
  }
}

class _MeetingCard extends StatelessWidget {
  final Meeting meeting;
  final bool isSent;
  final bool showActions;
  final bool expanded;
  final ValueChanged<bool> onToggle;

  const _MeetingCard({
    required this.meeting,
    required this.isSent,
    required this.showActions,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    // Better logic to determine other user: check against current user placeholder if needed
    // But for now we stick to the isSent flag which represents the tab source
    final otherUser = isSent ? meeting.invitee : meeting.requester;

    final currentUserId = MembersCacheService.instance.currentUserId;
    final isReschedulePending = meeting.rescheduleRequest != null &&
        meeting.rescheduleRequest!.status == 'pending';
    final canApproveReschedule = isReschedulePending &&
        (currentUserId != null
            ? meeting.rescheduleRequest!.requestedToUserId == currentUserId
            : (isSent
                ? meeting.rescheduleRequest!.requestedToUserId ==
                    meeting.requesterId
                : meeting.rescheduleRequest!.requestedToUserId ==
                    meeting.inviteeId));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () => onToggle(!expanded),
            leading: CircleAvatar(
              backgroundColor: AppColor.primary.withValues(alpha: 0.1),
              child: Text(
                otherUser.name.isNotEmpty
                    ? otherUser.name[0].toUpperCase()
                    : '?',
                style: AppTypography.labelMedium
                    .withColor(AppColor.primary)
                    .bold,
              ),
            ),
            title: Text(
              otherUser.name,
              style: AppTypography.titleSmall.bold,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              otherUser.companyName ?? 'Independent',
              maxLines: 1,
              style: AppTypography.bodySmall,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusBadge(status: meeting.status),
                const SizedBox(width: 4),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                ),
              ],
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (meeting.message.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColor.backgroundLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        meeting.message,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _IconLabel(
                    icon: Icons.calendar_today,
                    label: DateFormat(
                      'EEEE, dd MMM yyyy',
                    ).format(meeting.scheduledAt),
                  ),
                  const SizedBox(height: 10),
                  _IconLabel(
                    icon: Icons.access_time,
                    label: DateFormat('hh:mm a').format(meeting.scheduledAt),
                  ),
                  const SizedBox(height: 10),
                  _IconLabel(icon: Icons.location_on, label: meeting.place),

                  // Proposed reschedule details
                  if (isReschedulePending) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColor.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColor.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: AppColor.warning,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Reschedule Proposal Pending',
                                style: AppTypography.bodySmall.bold
                                    .withColor(AppColor.warning),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _IconLabel(
                            icon: Icons.calendar_today,
                            label: DateFormat('EEEE, dd MMM yyyy').format(
                              meeting.rescheduleRequest!.newScheduledAt,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _IconLabel(
                            icon: Icons.access_time,
                            label: DateFormat('hh:mm a').format(
                              meeting.rescheduleRequest!.newScheduledAt,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _IconLabel(
                            icon: Icons.location_on,
                            label: meeting.rescheduleRequest!.newPlace,
                          ),
                          if (meeting.rescheduleRequest!.reason.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Reason: "${meeting.rescheduleRequest!.reason}"',
                              style: AppTypography.bodySmall.bold,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // ── ACTIONS FOR RECEIVED PENDING MEETINGS ──────────────────
                  if (showActions && !canApproveReschedule) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Decline Meeting Request',
                        backgroundColor: AppColor.error,
                        onPressed: () => context.read<MeetingBloc>().add(
                          RejectMeetingEvent(meeting.id),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Propose a New Time',
                        backgroundColor: AppColor.warning,
                        onPressed: () => _showRescheduleDialog(
                          context,
                          meeting,
                          context.read<MeetingBloc>(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Accept Meeting Request',
                        backgroundColor: AppColor.success,
                        onPressed: () => context.read<MeetingBloc>().add(
                          AcceptMeetingEvent(meeting.id),
                        ),
                      ),
                    ),
                  ] else if (showActions && canApproveReschedule) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Reject Reschedule',
                        backgroundColor: AppColor.error,
                        onPressed: () => context.read<MeetingBloc>().add(
                          RejectMeetingEvent(meeting.id),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Propose a New Time',
                        backgroundColor: AppColor.warning,
                        onPressed: () => _showRescheduleDialog(
                          context,
                          meeting,
                          context.read<MeetingBloc>(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Accept Reschedule',
                        backgroundColor: AppColor.success,
                        onPressed: () => context.read<MeetingBloc>().add(
                          ApproveMeetingRescheduleEvent(
                            meeting.rescheduleRequest!.id,
                          ),
                        ),
                      ),
                    ),
                  ] else if (canApproveReschedule) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Reject Reschedule',
                        backgroundColor: AppColor.error,
                        onPressed: () => context.read<MeetingBloc>().add(
                          RejectMeetingRescheduleEvent(
                            meeting.rescheduleRequest!.id,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Propose a New Time',
                        backgroundColor: AppColor.warning,
                        onPressed: () => _showRescheduleDialog(
                          context,
                          meeting,
                          context.read<MeetingBloc>(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Accept Reschedule',
                        backgroundColor: AppColor.success,
                        onPressed: () => context.read<MeetingBloc>().add(
                          ApproveMeetingRescheduleEvent(
                            meeting.rescheduleRequest!.id,
                          ),
                        ),
                      ),
                    ),
                  ] else if (meeting.isAccepted &&
                      meeting.scheduledAt.isBefore(DateTime.now())) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Log This Completed Meeting',
                        backgroundColor: AppColor.success,
                        onPressed: () {
                          final bloc = context.read<MeetingBloc>();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PeerMeetingFormScreen(
                                prefilledPeerName: otherUser.name,
                                prefilledPeerId: otherUser.id,
                                prefilledDate: meeting.scheduledAt,
                                prefilledPlace: meeting.place,
                                prefilledPeerAvatar: otherUser.profilePhotoUrl,
                                prefilledPeerCompanyName: otherUser.companyName,
                                prefilledPeerDesignation: otherUser.designation,
                              ),
                            ),
                          ).then((logged) {
                            if (logged == true) {
                              bloc.add(RemoveMeetingFromListEvent(meeting.id));
                            }
                          });
                        },
                      ),
                    ),
                  ] else if (meeting.isAccepted &&
                      !isSent &&
                      meeting.scheduledAt.isAfter(DateTime.now())) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Reschedule This Meeting',
                        backgroundColor: AppColor.warning,
                        onPressed: () => _showRescheduleDialog(
                          context,
                          meeting,
                          context.read<MeetingBloc>(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Reschedule Bottom Sheet ─────────────────────────────────────────────────

Future<void> _showRescheduleDialog(
  BuildContext context,
  Meeting meeting,
  MeetingBloc bloc,
) async {
  DateTime? selectedDate = meeting.scheduledAt;
  TimeOfDay? selectedTime = TimeOfDay.fromDateTime(meeting.scheduledAt);
  final placeController =
      TextEditingController(text: meeting.place);
  final reasonController = TextEditingController();

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Propose a New Time',
                  style: AppTypography.h3,
                ),
                Text(
                  'Suggest a different date, time or place for this meeting.',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: 20),

                // Date picker
                Text('Date', style: AppTypography.label),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? now,
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 730)),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(
                            primary: AppColor.buttonbackgroundcolor,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColor.borderLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 18, color: AppColor.buttonbackgroundcolor),
                        const SizedBox(width: 10),
                        Text(
                          selectedDate == null
                              ? 'Select date'
                              : DateFormat('dd MMM yyyy')
                                  .format(selectedDate!),
                          style: AppTypography.input,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Time picker
                Text('Time', style: AppTypography.label),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime ?? TimeOfDay.now(),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(
                            primary: AppColor.buttonbackgroundcolor,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedTime = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColor.borderLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.access_time,
                            size: 18, color: AppColor.buttonbackgroundcolor),
                        const SizedBox(width: 10),
                        Text(
                          selectedTime == null
                              ? 'Select time'
                              : selectedTime!.format(context),
                          style: AppTypography.input,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Place
                Text('Place', style: AppTypography.label),
                const SizedBox(height: 6),
                TextField(
                  controller: placeController,
                  decoration: InputDecoration(
                    hintText: 'Enter meeting location',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    filled: true,
                    fillColor: AppColor.backgroundLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Reason
                Text('Reason for Rescheduling', style: AppTypography.label),
                const SizedBox(height: 6),
                TextField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'e.g. I am not available at the old time.',
                    filled: true,
                    fillColor: AppColor.backgroundLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColor.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Submit
                SizedBox(
                  width: double.infinity,
                  child: PrimaryPillButton(
                    label: 'Send Reschedule Proposal',
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    onPressed: () {
                      if (selectedDate == null || selectedTime == null) return;
                      final newDateTime = DateTime(
                        selectedDate!.year,
                        selectedDate!.month,
                        selectedDate!.day,
                        selectedTime!.hour,
                        selectedTime!.minute,
                      );
                      bloc.add(RescheduleMeetingEvent(
                        meetingId: meeting.id,
                        newScheduledAt: newDateTime,
                        newPlace: placeController.text.trim().isEmpty
                            ? meeting.place
                            : placeController.text.trim(),
                        reason: reasonController.text.trim().isEmpty
                            ? 'No reason provided'
                            : reasonController.text.trim(),
                      ));
                      Navigator.pop(sheetCtx);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  placeController.dispose();
  reasonController.dispose();
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  String get _displayStatus {
    switch (status.toLowerCase()) {
      case 'reschedule_requested':
        return 'RESCHEDULE';
      case 'pending':
        return 'PENDING';
      case 'accepted':
        return 'ACCEPTED';
      case 'rejected':
        return 'REJECTED';
      default:
        return status.replaceAll('_', ' ').toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    Color color = AppColor.primary;
    final normalized = status.toLowerCase();
    if (normalized == 'accepted') color = AppColor.success;
    if (normalized == 'rejected') color = AppColor.error;
    if (normalized == 'reschedule_requested') color = AppColor.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _displayStatus,
        style: AppTypography.labelSmall.withColor(color).bold,
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  const _IconLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColor.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: AppTypography.bodySmall.medium)),
      ],
    );
  }
}
