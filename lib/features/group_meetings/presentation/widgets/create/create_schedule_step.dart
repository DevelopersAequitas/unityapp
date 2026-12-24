import 'package:flutter/material.dart';
import '../../../domain/entities/group_meeting_config.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../bloc/create_group_meeting_cubit.dart';
import '../../utils/group_meeting_actions.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import '../group_meeting_times_field.dart';
import 'create_add_tile.dart';
import 'create_step_page.dart';

/// Step 3: the times on offer, and the place.
class CreateScheduleStep extends StatelessWidget {
  final GroupMeetingDraft draft;
  final GroupMeetingConfig config;
  final CreateGroupMeetingCubit cubit;

  const CreateScheduleStep({
    super.key,
    required this.draft,
    required this.config,
    required this.cubit,
  });

  Future<void> _pickPlace(BuildContext context) async {
    final place = await GroupMeetingActions.pickPlace(
      context,
      current: draft.place,
    );
    if (place != null) cubit.placeChanged(place);
  }

  @override
  Widget build(BuildContext context) {
    final place = draft.place;
    return CreateStepPage(
      question: 'When and where?',
      help: config.maxTimes > 1
          ? 'Offer up to ${config.maxTimes} times, so more Peers can come.'
          : 'Choose the date, time and place.',
      children: [
        const CreateFieldLabel('Date and time'),
        GroupMeetingSection(
          child: GroupMeetingTimesField(
            times: draft.times,
            config: config,
            suggestedTime: GroupMeetingFormat.suggestedTime(draft.type),
            onChanged: cubit.timesChanged,
          ),
        ),
        const SizedBox(height: 12),
        const CreateFieldLabel('Place'),
        CreateAddTile(
          icon: Icons.location_on_outlined,
          label: place?.name ?? 'Pick place on map',
          hint: place == null
              ? 'You can also choose it later'
              : place.address == place.name
              ? null
              : place.address,
          onTap: () => _pickPlace(context),
        ),
      ],
    );
  }
}
