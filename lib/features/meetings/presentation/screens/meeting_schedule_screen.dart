import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/peer_meeting_form_screen.dart';
import '../../domain/entities/meeting.dart';
import '../bloc/meeting_bloc.dart';
import '../bloc/meeting_event.dart';
import '../bloc/meeting_state.dart';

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
      body: Column(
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
              tabs: const [
                Tab(text: 'Sent', icon: Icon(Icons.send, size: 18)),
                Tab(text: 'Received', icon: Icon(Icons.mail_outline, size: 18)),
                Tab(text: 'History', icon: Icon(Icons.history, size: 18)),
              ],
            ),
          ),
          Expanded(
            child: BlocListener<MeetingBloc, MeetingState>(
              listener: (context, state) {
                if (state.successMessage != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.successMessage!)),
                  );
                  _loadAll();
                } else if (state.error != null) {
                  // Show error only if it's a global error or action error
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.error!),
                      backgroundColor: AppColor.error,
                    ),
                  );
                }
              },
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
          ),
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
                const Icon(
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
                    (widget.type == 'history' && meeting.status == 'accepted'),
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
            title: Text(otherUser.name, style: AppTypography.titleSmall.bold),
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
                  if (showActions) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => context.read<MeetingBloc>().add(
                              RejectMeetingEvent(meeting.id),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColor.error,
                              side: BorderSide(color: AppColor.error),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            label: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 18),
                            onPressed: () => context.read<MeetingBloc>().add(
                              AcceptMeetingEvent(meeting.id),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.success,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            label: const Text('Accept'),
                          ),
                        ),
                      ],
                    ),
                  ] else if (meeting.isAccepted) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.flag),
                        label: const Text('End Meeting & Share Feedback'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.push(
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

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = AppColor.primary;
    if (status == 'accepted') color = AppColor.success;
    if (status == 'rejected') color = AppColor.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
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
