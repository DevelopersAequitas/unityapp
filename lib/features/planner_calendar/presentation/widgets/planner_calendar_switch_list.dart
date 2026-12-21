import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_calendar_connection_bloc.dart';
import '../bloc/planner_calendar_connection_event.dart';
import '../bloc/planner_calendar_connection_state.dart';

class PlannerCalendarSwitchList extends StatelessWidget {
  final PlannerCalendarConnectionState state;

  const PlannerCalendarSwitchList({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerCalendarConnectionBloc>();
    final calendars = state.connection.calendars;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        PlannerSectionCard(
          title: 'Calendars',
          icon: Icons.event_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose which calendars appear in Peers Activity.',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
              if (calendars.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No calendars found. Add your Google account in your phone settings.',
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ),
              for (final c in calendars)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: c.isSelected,
                  onChanged: state.isBusy
                      ? null
                      : (v) => bloc.add(PlannerCalendarToggled(c.id, v)),
                  title: Text(
                    c.name,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: c.accountName == null
                      ? null
                      : Text(
                          c.isGoogle
                              ? '${c.accountName} · Google'
                              : c.accountName!,
                          style: AppTypography.bodySmall.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                ),
            ],
          ),
        ),
        TextButton(
          onPressed: state.isBusy
              ? null
              : () => bloc.add(const PlannerDisconnectPressed()),
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          child: Text(
            'Disconnect',
            style: AppTypography.bodyLarge.copyWith(color: p.danger),
          ),
        ),
      ],
    );
  }
}
