import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/create_group_meeting_cubit.dart';
import '../widgets/create/create_steps_view.dart';
import '../widgets/create/create_unavailable_view.dart';
import '../widgets/sheets/confirm_step_dialog.dart';

class CreateGroupMeetingScreen extends StatelessWidget {
  const CreateGroupMeetingScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => CreateGroupMeetingCubit(
      createMeeting: context.read<AppDependencies>().groupMeeting.create,
      getConfig: context.read<AppDependencies>().groupMeeting.getConfig,
    )..loadConfig(),
    child: const _CreateView(),
  );
}

class _CreateView extends StatelessWidget {
  const _CreateView();

  void _onChange(BuildContext context, CreateGroupMeetingState state) {
    final created = state.created;
    if (created != null) {
      AppSnackBar.showSuccess(
        context,
        "Your group meeting is set. We'll tell you when Peers reply.",
      );
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.groupMeeting,
        arguments: created.id,
      );
    } else if (state.error != null) {
      AppSnackBar.showError(context, state.error);
    } else if (state.problem != null) {
      AppSnackBar.showInfo(context, state.problem!);
    }
  }

  /// Back goes one step back; from the first step it asks before leaving.
  Future<void> _onBack(
    BuildContext context,
    CreateGroupMeetingState state,
  ) async {
    if (state.isSending) return;
    if (!state.step.isFirst) {
      context.read<CreateGroupMeetingCubit>().wentBack();
      return;
    }
    final leave = await confirmGroupMeetingStep(
      context,
      title: 'Leave without inviting?',
      message: 'What you have filled in will be lost.',
      action: 'Leave',
    );
    if (leave && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<CreateGroupMeetingCubit, CreateGroupMeetingState>(
    listener: _onChange,
    builder: (context, state) {
      final config = state.config;
      final canLeave =
          state.step.isFirst && !state.draft.isStarted && !state.isSending;
      return PopScope(
        canPop: canLeave,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onBack(context, state);
        },
        child: Scaffold(
          backgroundColor: PlannerPalette.of(context).background,
          appBar: AppCommonBar(
            title: 'Create Group Meeting',
            showBack: true,
            onBackTap: () => Navigator.maybePop(context),
          ),
          body: ValueListenableBuilder(
            valueListenable: ActivityLimitsService.instance.limits,
            builder: (context, limits, _) {
              final limit = limits['group_meeting.create'];
              // Never takes away a form that is being sent or was just sent.
              final isUsedUp =
                  limit?.allowed == false &&
                  !state.isSending &&
                  state.created == null;
              return config != null && config.canCreate && !isUsedUp
                  ? CreateStepsView(state: state, config: config)
                  : CreateUnavailableView(
                      state: state,
                      limit: isUsedUp ? limit : null,
                      onRetry: context
                          .read<CreateGroupMeetingCubit>()
                          .loadConfig,
                    );
            },
          ),
        ),
      );
    },
  );
}
