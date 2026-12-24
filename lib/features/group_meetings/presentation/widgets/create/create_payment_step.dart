import 'package:flutter/material.dart';
import '../../../domain/entities/group_meeting_config.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../bloc/create_group_meeting_cubit.dart';
import '../group_meeting_billing_field.dart';
import 'create_step_page.dart';

/// Step 4: who pays.
class CreatePaymentStep extends StatelessWidget {
  final GroupMeetingDraft draft;
  final GroupMeetingConfig config;
  final CreateGroupMeetingCubit cubit;

  const CreatePaymentStep({
    super.key,
    required this.draft,
    required this.config,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) => CreateStepPage(
    question: 'Who takes care of the bill?',
    help: 'Your guests see this before they accept. You pay at the venue.',
    children: [
      GroupMeetingBillingField(
        billing: draft.billing,
        sponsorIds: draft.sponsorIds,
        guests: draft.guests,
        options: config.billingModes,
        onChanged: cubit.billingChanged,
      ),
    ],
  );
}
