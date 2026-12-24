import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_actions.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import '../sheets/edit_times_sheet.dart';

/// The confirmed time, or the times on offer and how many can come.
class MeetingWhenSection extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool canEdit;

  const MeetingWhenSection({
    super.key,
    required this.meeting,
    required this.canEdit,
  });

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    final times = await EditTimesSheet.show(context, meeting, config);
    if (times != null) cubit.change(GroupMeetingChanges(times: times));
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final value = AppTypography.bodyLarge.copyWith(
      color: p.textPrimary,
      fontWeight: FontWeight.w500,
    );
    final confirmed = meeting.confirmedStartsAt;
    return GroupMeetingSection(
      title: 'When',
      actionLabel: canEdit ? 'Change' : null,
      onAction: () => _change(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (confirmed != null)
            Text(GroupMeetingFormat.dateTime(confirmed), style: value)
          else
            for (final time in meeting.times) ...[
              Text(GroupMeetingFormat.dateTime(time.startsAt), style: value),
              if (meeting.accepted.isNotEmpty)
                Text(
                  '${time.availableUserIds.length} of ${meeting.accepted.length} guests can come',
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              const SizedBox(height: 8),
            ],
          if (meeting.status == GroupMeetingStatus.confirmed &&
              !meeting.hasStarted)
            TextButton.icon(
              onPressed: () =>
                  GroupMeetingActions.addToCalendar(context, meeting),
              icon: const Icon(Icons.event_available_outlined, size: 20),
              label: const Text('Add to calendar'),
              style: TextButton.styleFrom(
                foregroundColor: AppColor.primaryBlue,
                padding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
    );
  }
}
