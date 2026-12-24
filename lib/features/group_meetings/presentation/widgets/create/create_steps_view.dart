import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/activity_limit_note.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../../core/widgets/responsive_container.dart';
import '../../../domain/entities/group_meeting_config.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../bloc/create_group_meeting_cubit.dart';
import 'create_bottom_bar.dart';
import 'create_guests_step.dart';
import 'create_occasion_step.dart';
import 'create_payment_step.dart';
import 'create_progress_header.dart';
import 'create_review_step.dart';
import 'create_schedule_step.dart';

/// The current step between the progress bar and the buttons.
class CreateStepsView extends StatelessWidget {
  final CreateGroupMeetingState state;
  final GroupMeetingConfig config;

  const CreateStepsView({super.key, required this.state, required this.config});

  void _next(BuildContext context, CreateGroupMeetingCubit cubit) {
    FocusScope.of(context).unfocus();
    if (!state.step.isLast) {
      cubit.continued();
    } else if (OfflineGuard.check(context, actionName: 'send invitations')) {
      cubit.send();
    }
  }

  Widget _step(CreateGroupMeetingCubit cubit) {
    final draft = state.draft;
    return switch (state.step) {
      GroupMeetingStep.occasion => CreateOccasionStep(
        draft: draft,
        config: config,
        cubit: cubit,
      ),
      GroupMeetingStep.guests => CreateGuestsStep(
        draft: draft,
        config: config,
        cubit: cubit,
      ),
      GroupMeetingStep.schedule => CreateScheduleStep(
        draft: draft,
        config: config,
        cubit: cubit,
      ),
      GroupMeetingStep.payment => CreatePaymentStep(
        draft: draft,
        config: config,
        cubit: cubit,
      ),
      GroupMeetingStep.review => CreateReviewStep(
        draft: draft,
        onEdit: cubit.openedStep,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CreateGroupMeetingCubit>();
    return Column(
      children: [
        CreateProgressHeader(step: state.step),
        if (state.step.isFirst)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: ActivityLimitNote('group_meeting.create'),
          ),
        Expanded(
          child: AbsorbPointer(
            absorbing: state.isSending,
            child: ResponsiveContainer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeInOut,
                switchOutCurve: Curves.easeInOut,
                child: KeyedSubtree(
                  key: ValueKey(state.step),
                  child: _step(cubit),
                ),
              ),
            ),
          ),
        ),
        CreateBottomBar(
          showBack: !state.step.isFirst,
          isLast: state.step.isLast,
          isSending: state.isSending,
          onBack: cubit.wentBack,
          onNext: () => _next(context, cubit),
        ),
      ],
    );
  }
}
