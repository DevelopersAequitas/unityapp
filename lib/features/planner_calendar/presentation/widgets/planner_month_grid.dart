import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_calendar_bloc.dart';
import '../bloc/planner_calendar_event.dart';
import '../bloc/planner_calendar_state.dart';

class PlannerMonthGrid extends StatelessWidget {
  final PlannerCalendarState state;

  const PlannerMonthGrid({super.key, required this.state});

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final first = state.month;
    final lead = first.weekday - 1;
    final days = DateTime(first.year, first.month + 1, 0).day;
    final rows = ((lead + days) / 7).ceil();
    final today = DateTime.now();
    return Column(
      children: [
        Row(
          children: [
            for (final l in _labels)
              Expanded(
                child: Center(
                  child: Text(
                    l,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _cell(context, p, r * 7 + c - lead + 1, days, today),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    PlannerPalette p,
    int dayNumber,
    int days,
    DateTime today,
  ) {
    if (dayNumber < 1 || dayNumber > days) return const SizedBox(height: 44);
    final day = DateTime(state.month.year, state.month.month, dayNumber);
    final selected = day == state.selectedDay;
    final isToday = day == DateTime(today.year, today.month, today.day);
    final hasEvents = state.events.any((e) => e.occursOn(day));
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.read<PlannerCalendarBloc>().add(
        PlannerCalendarDaySelected(day),
      ),
      child: SizedBox(
        height: 44,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? p.accent : null,
              border: isToday && !selected
                  ? Border.all(color: p.accent, width: 1.5)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$dayNumber',
                  style: AppTypography.bodyLarge.copyWith(
                    color: selected ? p.surface : p.textPrimary,
                  ),
                ),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasEvents
                        ? (selected ? p.surface : p.accent)
                        : p.surface.withValues(alpha: 0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
