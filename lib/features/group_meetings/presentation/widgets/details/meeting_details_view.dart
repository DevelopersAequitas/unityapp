import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/responsive_container.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import 'meeting_guests_section.dart';
import 'meeting_outcome_section.dart';
import 'meeting_plan_sections.dart';
import 'meeting_type_section.dart';
import 'meeting_when_section.dart';

/// Everything about one meeting, top to bottom.
class MeetingDetailsView extends StatelessWidget {
  final GroupMeetingEntity meeting;

  const MeetingDetailsView({super.key, required this.meeting});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final canEdit = meeting.isHost && meeting.isChangeable;
    final closed = _closedText();
    return RefreshIndicator(
      onRefresh: context.read<GroupMeetingCubit>().load,
      child: ResponsiveContainer(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _Header(meeting: meeting),
            const SizedBox(height: 16),
            if (closed != null)
              GroupMeetingSection(
                child: Text(
                  closed,
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
            if (meeting.type != null || canEdit)
              MeetingTypeSection(meeting: meeting, canEdit: canEdit),
            MeetingWhenSection(meeting: meeting, canEdit: canEdit),
            MeetingWhereSection(meeting: meeting, canEdit: canEdit),
            MeetingBillSection(meeting: meeting, canEdit: canEdit),
            MeetingGuestsSection(meeting: meeting, canEdit: canEdit),
            if (meeting.outcomeNote != null || meeting.outcomePhotoUrl != null)
              MeetingOutcomeSection(meeting: meeting),
          ],
        ),
      ),
    );
  }

  /// Why there is nothing left to do here.
  String? _closedText() => switch (meeting.status) {
    GroupMeetingStatus.cancelled =>
      'This group meeting was cancelled by the host.',
    GroupMeetingStatus.expired =>
      'The offered times passed before this group meeting was confirmed.',
    _ when meeting.myStatus == GroupMeetingGuestStatus.closed =>
      'The group meeting was confirmed before you replied, so this invitation is closed.',
    _ when meeting.myStatus == GroupMeetingGuestStatus.left =>
      'You left this group meeting.',
    _
        when meeting.myStatus == GroupMeetingGuestStatus.declined &&
            meeting.openSeats == 0 =>
      'You declined, and this group meeting is now full.',
    _ => null,
  };
}

class _Header extends StatelessWidget {
  final GroupMeetingEntity meeting;

  const _Header({required this.meeting});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final (status, color) = GroupMeetingFormat.status(meeting.status);
    final note = meeting.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                meeting.title,
                style: AppTypography.titleLarge.copyWith(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GroupMeetingPill(label: status, color: color),
          ],
        ),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(
            note,
            style: AppTypography.bodyMedium.copyWith(color: p.textSecondary),
          ),
        ],
      ],
    );
  }
}
