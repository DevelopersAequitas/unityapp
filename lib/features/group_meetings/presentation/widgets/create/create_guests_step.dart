import 'package:flutter/material.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../domain/entities/group_meeting_config.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../bloc/create_group_meeting_cubit.dart';
import '../../utils/group_meeting_actions.dart';
import '../group_meeting_seats_field.dart';
import '../group_meeting_surfaces.dart';
import 'create_add_tile.dart';
import 'create_step_page.dart';

/// Step 2: how many guests, and who.
class CreateGuestsStep extends StatelessWidget {
  final GroupMeetingDraft draft;
  final GroupMeetingConfig config;
  final CreateGroupMeetingCubit cubit;

  const CreateGuestsStep({
    super.key,
    required this.draft,
    required this.config,
    required this.cubit,
  });

  Future<void> _pick(BuildContext context) async {
    if (!config.allowsSeats(draft.guestSeats)) {
      AppSnackBar.showInfo(context, config.seatsMessage);
      return;
    }
    final guests = await GroupMeetingActions.pickPeers(
      context,
      selected: draft.guests,
      limit: draft.guestSeats,
      canInviteFreePeers: config.canInviteFreePeers,
    );
    if (guests != null) cubit.guestsChanged(guests);
  }

  @override
  Widget build(BuildContext context) => CreateStepPage(
    question: 'Who would you like to meet?',
    help: 'Small groups make better conversations. You are not counted.',
    children: [
      const CreateFieldLabel('Number of guests'),
      GroupMeetingSeatsField(
        seats: draft.guestSeats,
        config: config,
        onChanged: cubit.seatsChanged,
      ),
      const SizedBox(height: 24),
      CreateFieldLabel('Peers (${draft.guests.length} of ${draft.guestSeats})'),
      CreateAddTile(
        icon: Icons.person_add_alt_outlined,
        label: draft.guests.isEmpty ? 'Select Peers' : 'Change Peers',
        hint: draft.guests.isEmpty
            ? 'From your connections and all Peers'
            : null,
        onTap: () => _pick(context),
      ),
      const SizedBox(height: 12),
      for (final guest in draft.guests) GroupMeetingPeerRow(peer: guest),
    ],
  );
}
