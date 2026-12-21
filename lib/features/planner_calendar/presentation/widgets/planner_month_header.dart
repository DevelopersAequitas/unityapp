import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_calendar_bloc.dart';
import '../bloc/planner_calendar_event.dart';

const List<String> plannerMonthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

class PlannerMonthHeader extends StatelessWidget {
  final DateTime month;

  const PlannerMonthHeader({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerCalendarBloc>();
    return Row(
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: 'Previous month',
          onPressed: () => bloc.add(const PlannerCalendarMonthShifted(-1)),
          icon: Icon(Icons.chevron_left, size: 24, color: p.textPrimary),
        ),
        Expanded(
          child: Text(
            '${plannerMonthNames[month.month - 1]} ${month.year}',
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w500,
              color: p.textPrimary,
            ),
          ),
        ),
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: 'Next month',
          onPressed: () => bloc.add(const PlannerCalendarMonthShifted(1)),
          icon: Icon(Icons.chevron_right, size: 24, color: p.textPrimary),
        ),
      ],
    );
  }
}
