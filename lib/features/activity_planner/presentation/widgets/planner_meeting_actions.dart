import 'package:flutter/material.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import 'planner_hub_actions.dart';

/// One-to-one meetings from inside the planner. The schedule form opens at
/// once, on top of where the member is, and closing it leaves them there.
class PlannerMeetingActions {
  const PlannerMeetingActions._();

  static Future<void> schedule(BuildContext context) {
    return ScheduleP2pMeetingSheet.show(
      context,
      onSuccess: () {
        AppSnackBar.showSuccess(context, 'Meeting request sent');
        PlannerHubActions.refreshAll(context);
      },
    );
  }
}
