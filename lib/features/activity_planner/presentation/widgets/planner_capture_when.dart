import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_capture_cubit.dart';
import '../capture/planner_capture_models.dart';
import '../utils/planner_formatters.dart';
import '../utils/planner_palette.dart';

/// The date (and time) found in the text, or a prompt to add one. Tapping
/// changes it; the cross removes it.
class PlannerCaptureWhen extends StatelessWidget {
  final PlannerCaptureState state;

  const PlannerCaptureWhen({super.key, required this.state});

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final cubit = context.read<PlannerCaptureCubit>();
    final day = await showDatePicker(
      context: context,
      initialDate: state.when ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (day == null || !context.mounted) return;
    if (state.type == PlannerCaptureType.milestone) {
      return cubit.whenChosen(day, hasTime: false);
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(state.when ?? now),
      helpText: state.type == PlannerCaptureType.reminder
          ? 'Remind me at'
          : 'Time (optional)',
    );
    cubit.whenChosen(
      DateTime(
        day.year,
        day.month,
        day.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      ),
      hasTime: time != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final when = state.when;
    final late = state.needsTime;
    final color = late ? p.danger : p.accent;
    final label = when == null
        ? (late ? 'Add a date and time' : 'Add a date')
        : '${PlannerFormatters.date(when, DateTime.now())}'
              '${state.hasTime ? ', ${PlannerFormatters.time(when)}' : ''}';
    return Row(
      children: [
        Flexible(
          child: Material(
            color: color.withValues(alpha: 0.1),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => _pick(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.event_outlined, size: 20, color: color),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (when != null)
          IconButton(
            tooltip: 'Remove date',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Icon(Icons.close, size: 20, color: p.textSecondary),
            onPressed: () => context.read<PlannerCaptureCubit>().whenChosen(
              null,
              hasTime: false,
            ),
          ),
      ],
    );
  }
}
