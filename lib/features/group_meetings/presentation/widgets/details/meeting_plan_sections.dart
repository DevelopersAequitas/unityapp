import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_actions.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_place_view.dart';
import '../group_meeting_surfaces.dart';
import '../sheets/edit_billing_sheet.dart';

/// Where it is.
class MeetingWhereSection extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool canEdit;

  const MeetingWhereSection({
    super.key,
    required this.meeting,
    required this.canEdit,
  });

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final place = await GroupMeetingActions.pickPlace(
      context,
      current: meeting.place,
    );
    if (place != null) cubit.change(GroupMeetingChanges(place: place));
  }

  @override
  Widget build(BuildContext context) {
    final place = meeting.place;
    return GroupMeetingSection(
      title: 'Where',
      actionLabel: canEdit ? (place == null ? 'Pick on map' : 'Change') : null,
      onAction: () => _change(context),
      child: place != null
          ? GroupMeetingPlaceView(place: place)
          : Text(
              meeting.isHost
                  ? 'Pick a place before you confirm.'
                  : 'The host has not chosen a place yet.',
              style: AppTypography.bodySmall.copyWith(
                color: PlannerPalette.of(context).textSecondary,
              ),
            ),
    );
  }
}

/// Who pays.
class MeetingBillSection extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool canEdit;

  const MeetingBillSection({
    super.key,
    required this.meeting,
    required this.canEdit,
  });

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    final changes = await EditBillingSheet.show(context, meeting, config);
    if (changes != null) cubit.change(changes);
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return GroupMeetingSection(
      title: 'Who pays',
      actionLabel: canEdit ? 'Change' : null,
      onAction: () => _change(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            GroupMeetingFormat.whoPays(meeting),
            style: AppTypography.bodyLarge.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (meeting.billing == GroupMeetingBilling.split)
            Text(
              'Everyone pays an equal share at the venue.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
        ],
      ),
    );
  }
}
