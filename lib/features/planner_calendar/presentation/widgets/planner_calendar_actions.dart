import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/planner_meeting_actions.dart';

/// Under the month: book a one-to-one meeting right here, and reach the
/// phone calendar sync. A small dot on the sync button means it is off.
class PlannerCalendarActions extends StatelessWidget {
  final bool isConnected;
  final VoidCallback onManage;

  const PlannerCalendarActions({
    super.key,
    required this.isConnected,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => PlannerMeetingActions.schedule(context),
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.event_available_outlined, size: 24),
              label: Text(
                'Schedule a meeting',
                style: AppTypography.bodyLarge.copyWith(
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: isConnected
                ? 'Phone calendar sync is on'
                : 'Sync your phone calendar',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: onManage,
            icon: Badge(
              isLabelVisible: !isConnected,
              backgroundColor: p.danger,
              smallSize: 8,
              child: Icon(
                isConnected ? Icons.event_repeat : Icons.sync_outlined,
                size: 24,
                color: p.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
