import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/group_meeting_cubit.dart';
import '../widgets/details/meeting_action_bar.dart';
import '../widgets/details/meeting_details_view.dart';

/// One meeting, for its host and its guests. Messages, notifications and links
/// all open this page.
class GroupMeetingScreen extends StatelessWidget {
  final String meetingId;

  const GroupMeetingScreen({super.key, required this.meetingId});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => GroupMeetingCubit(
      meetings: context.read<AppDependencies>().groupMeeting,
      meetingId: meetingId,
    )..load(),
    child: BlocConsumer<GroupMeetingCubit, GroupMeetingState>(
      listenWhen: (before, now) => now.notice != null && before != now,
      listener: (context, state) => state.noticeIsError
          ? AppSnackBar.showError(context, state.notice)
          : AppSnackBar.showSuccess(context, state.notice!),
      builder: (context, state) {
        final meeting = state.meeting;
        return Scaffold(
          backgroundColor: PlannerPalette.of(context).background,
          appBar: AppCommonBar(
            title: 'Group Meeting',
            showBack: true,
            onBackTap: () => Navigator.maybePop(context),
          ),
          bottomNavigationBar: meeting == null
              ? null
              : MeetingActionBar(meeting: meeting, isBusy: state.isBusy),
          body: SafeArea(
            top: false,
            child: meeting != null
                ? MeetingDetailsView(meeting: meeting)
                : state.loadError != null
                ? AppErrorView(
                    message: state.loadError,
                    onRetry: context.read<GroupMeetingCubit>().load,
                  )
                : const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
          ),
        );
      },
    ),
  );
}
