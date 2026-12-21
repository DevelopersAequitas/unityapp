import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../bloc/planner_calendar_connection_bloc.dart';
import '../bloc/planner_calendar_connection_event.dart';
import '../bloc/planner_calendar_connection_state.dart';
import '../widgets/planner_connection_body.dart';

/// Pops with `true` when what the calendar shows has changed.
class PlannerCalendarSettingsScreen extends StatelessWidget {
  const PlannerCalendarSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner.calendar;
    return BlocProvider(
      create: (_) => PlannerCalendarConnectionBloc(
        getConnection: deps.getConnection,
        connect: deps.connect,
        setSelected: deps.setSelected,
        disconnect: deps.disconnect,
        openSettings: deps.openSettings,
      )..add(const PlannerConnectionRequested()),
      child:
          BlocConsumer<
            PlannerCalendarConnectionBloc,
            PlannerCalendarConnectionState
          >(
            listenWhen: (a, b) => b.errorMessage != null,
            listener: (context, s) =>
                AppSnackBar.showError(context, s.errorMessage!),
            builder: (context, state) => PopScope<bool>(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) Navigator.pop(context, state.didChange);
              },
              child: PlannerBackdrop(
                child: Scaffold(
                  backgroundColor: AppColor.transparent,
                  appBar: AppCommonBar(
                    title: 'Google Calendar',
                    showBack: true,
                  ),
                  body: ResponsiveContainer(
                    maxWidth: 640,
                    child: _body(context, state),
                  ),
                ),
              ),
            ),
          ),
    );
  }

  Widget _body(BuildContext context, PlannerCalendarConnectionState state) {
    switch (state.status) {
      case PlannerConnectionStatus.loading:
        return const PlannerSkeletonList();
      case PlannerConnectionStatus.failure:
        return AppErrorView(
          message: 'Could not read your calendar settings.',
          screenName: 'Peers Activity Calendar Settings',
          onRetry: () => context.read<PlannerCalendarConnectionBloc>().add(
            const PlannerConnectionRequested(),
          ),
        );
      case PlannerConnectionStatus.ready:
        return PlannerConnectionBody(state: state);
    }
  }
}
