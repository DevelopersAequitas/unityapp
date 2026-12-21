import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_calendar_connection_entity.dart';
import '../bloc/planner_calendar_connection_bloc.dart';
import '../bloc/planner_calendar_connection_event.dart';
import '../bloc/planner_calendar_connection_state.dart';
import 'planner_calendar_switch_list.dart';

class PlannerConnectionBody extends StatelessWidget {
  final PlannerCalendarConnectionState state;

  const PlannerConnectionBody({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerCalendarConnectionBloc>();
    final c = state.connection;
    if (c.isConnected) {
      return PlannerCalendarSwitchList(state: state);
    }
    final blocked =
        c.access == PlannerCalendarAccess.denied ||
        c.access == PlannerCalendarAccess.restricted;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        PlannerSectionCard(
          title: 'Show your phone calendar',
          icon: Icons.event_outlined,
          child: Text(
            blocked
                ? 'Calendar access is off. Allow it in your phone settings to see your events here.'
                : 'Show events from the Google account on your phone. They are read on this device only and are never uploaded.',
            style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
          ),
        ),
        PlannerPrimaryButton(
          label: blocked ? 'Review permissions' : 'Connect Google Calendar',
          isLoading: state.isBusy,
          onPressed: () => blocked
              ? bloc.add(const PlannerOpenSettingsPressed())
              : bloc.add(const PlannerConnectPressed()),
        ),
        if (blocked)
          TextButton(
            onPressed: () => bloc.add(const PlannerConnectionRequested()),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text(
              'I have allowed it',
              style: AppTypography.bodyLarge.copyWith(color: p.accent),
            ),
          ),
      ],
    );
  }
}
