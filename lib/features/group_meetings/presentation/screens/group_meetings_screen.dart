import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../bloc/group_meetings_cubit.dart';
import '../widgets/group_meeting_card.dart';

/// The member's meetings: invitations, upcoming and past.
class GroupMeetingsScreen extends StatefulWidget {
  final GroupMeetingTab initialTab;

  const GroupMeetingsScreen({
    super.key,
    this.initialTab = GroupMeetingTab.upcoming,
  });

  @override
  State<GroupMeetingsScreen> createState() => _GroupMeetingsScreenState();
}

class _GroupMeetingsScreenState extends State<GroupMeetingsScreen> {
  late final Map<GroupMeetingTab, GroupMeetingsCubit> _cubits = {
    for (final tab in GroupMeetingTab.values)
      tab: GroupMeetingsCubit(
        getMeetings: context.read<AppDependencies>().groupMeeting.getList,
        tab: tab,
      )..load(),
  };

  @override
  void dispose() {
    for (final cubit in _cubits.values) {
      cubit.close();
    }
    super.dispose();
  }

  /// A reply or a change moves a meeting between tabs, so all of them reload.
  Future<void> _open(String route, [Object? arguments]) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (!mounted) return;
    for (final cubit in _cubits.values) {
      cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return DefaultTabController(
      length: GroupMeetingTab.values.length,
      initialIndex: widget.initialTab.index,
      child: Scaffold(
        backgroundColor: p.background,
        appBar: AppCommonBar(
          title: 'Group Meeting',
          showBack: Navigator.canPop(context),
          onBackTap: () => Navigator.maybePop(context),
          bottom: TabBar(
            labelColor: AppColor.primaryBlue,
            unselectedLabelColor: p.textSecondary,
            indicatorColor: AppColor.primaryBlue,
            tabs: const [
              Tab(text: 'Invitations'),
              Tab(text: 'Upcoming'),
              Tab(text: 'Past'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _open(AppRoutes.createGroupMeeting),
          backgroundColor: AppColor.primaryBlue,
          foregroundColor: AppColor.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Create Group Meeting'),
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveContainer(
            child: TabBarView(
              children: [
                for (final tab in GroupMeetingTab.values)
                  BlocProvider.value(
                    value: _cubits[tab]!,
                    child: _GroupMeetingList(
                      onOpen: (meeting) =>
                          _open(AppRoutes.groupMeeting, meeting.id),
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

class _GroupMeetingList extends StatelessWidget {
  final ValueChanged<GroupMeetingEntity> onOpen;

  const _GroupMeetingList({required this.onOpen});

  static String _emptyText(GroupMeetingTab tab) => switch (tab) {
    GroupMeetingTab.invitations =>
      'When a Peer invites you to a group meeting, it shows here.',
    GroupMeetingTab.upcoming =>
      'Good business starts with a good conversation. Create a group meeting and invite your Peers.',
    GroupMeetingTab.past => 'Group meetings you have been to will show here.',
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GroupMeetingsCubit>();
    final p = PlannerPalette.of(context);
    return BlocBuilder<GroupMeetingsCubit, GroupMeetingsState>(
      builder: (context, state) {
        if (state.items.isEmpty) {
          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }
          if (state.error != null) {
            return AppErrorView(message: state.error, onRetry: cubit.load);
          }
        }
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              if (scroll.metrics.axis == Axis.vertical &&
                  scroll.metrics.extentAfter < 300) {
                cubit.loadMore();
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (state.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 80, 24, 0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.table_restaurant_outlined,
                          size: 48,
                          color: p.textDisabled,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _emptyText(cubit.tab),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final meeting in state.items)
                  GroupMeetingCard(
                    meeting: meeting,
                    onTap: () => onOpen(meeting),
                  ),
                if (state.isLoadingMore)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
