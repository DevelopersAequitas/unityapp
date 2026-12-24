import 'package:flutter/material.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../group_meeting_times_field.dart';
import 'ask_again_hint.dart';
import 'group_meeting_sheet.dart';

/// Changes the offered times. Returns the new ones.
class EditTimesSheet extends StatefulWidget {
  final List<DateTime> times;
  final GroupMeetingConfig config;

  const EditTimesSheet._({required this.times, required this.config});

  static Future<List<DateTime>?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
    GroupMeetingConfig config,
  ) => GroupMeetingSheet.show<List<DateTime>>(
    context,
    EditTimesSheet._(
      times: meeting.upcomingTimes.map((t) => t.startsAt).toList(),
      config: config,
    ),
  );

  @override
  State<EditTimesSheet> createState() => _EditTimesSheetState();
}

class _EditTimesSheetState extends State<EditTimesSheet> {
  late List<DateTime> _times = widget.times;

  @override
  Widget build(BuildContext context) => GroupMeetingSheet(
    title: 'Change the time',
    children: [
      GroupMeetingTimesField(
        times: _times,
        config: widget.config,
        onChanged: (times) => setState(() => _times = times),
      ),
      const SizedBox(height: 8),
      const AskAgainHint(),
      const SizedBox(height: 16),
      PrimaryPillButton(
        label: 'Save',
        showArrow: false,
        onPressed: _times.isEmpty ? null : () => Navigator.pop(context, _times),
      ),
    ],
  );
}
