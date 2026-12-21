import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../bloc/planner_calendar_bloc.dart';
import '../bloc/planner_calendar_event.dart';
import '../bloc/planner_calendar_state.dart';
import 'planner_calendar_actions.dart';
import 'planner_day_agenda.dart';
import 'planner_month_grid.dart';
import 'planner_month_header.dart';

class PlannerCalendarView extends StatelessWidget {
  final bool isConnected;
  final VoidCallback onManage;

  const PlannerCalendarView({
    super.key,
    required this.isConnected,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerCalendarBloc, PlannerCalendarState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, s) => AppSnackBar.showError(context, s.actionError!),
      builder: (context, state) {
        final bloc = context.read<PlannerCalendarBloc>();
        if (state.status == PlannerCalendarStatus.failure) {
          return AppErrorView(
            message: state.errorMessage,
            screenName: 'Peers Activity Calendar',
            onRetry: () => bloc.add(const PlannerCalendarRequested()),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            bloc.add(const PlannerCalendarRequested(refresh: true));
            await bloc.stream.firstWhere((s) => !s.isRefreshing);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 96),
            children: [
              _MonthCard(state: state),
              PlannerCalendarActions(
                isConnected: isConnected,
                onManage: onManage,
              ),
              if (state.status == PlannerCalendarStatus.success)
                PlannerDayAgenda(
                  day: state.selectedDay,
                  events: state.eventsOn(state.selectedDay),
                )
              else
                const SizedBox(height: 240, child: PlannerSkeletonList()),
            ],
          ),
        );
      },
    );
  }
}

/// Month header and grid on one rounded card.
class _MonthCard extends StatelessWidget {
  final PlannerCalendarState state;

  const _MonthCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          PlannerMonthHeader(month: state.month),
          PlannerMonthGrid(state: state),
        ],
      ),
    );
  }
}
