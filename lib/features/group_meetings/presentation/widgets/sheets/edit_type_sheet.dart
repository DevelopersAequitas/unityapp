import 'package:flutter/material.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../create/meeting_type_grid.dart';
import 'ask_again_hint.dart';
import 'group_meeting_sheet.dart';

/// Changes the type. Food and drink choices start over with it.
class EditTypeSheet extends StatefulWidget {
  final String? current;
  final List<GroupMeetingType> types;

  const EditTypeSheet._({required this.current, required this.types});

  static Future<GroupMeetingChanges?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
    GroupMeetingConfig config,
  ) => GroupMeetingSheet.show<GroupMeetingChanges>(
    context,
    EditTypeSheet._(current: meeting.type?.key, types: config.types),
  );

  @override
  State<EditTypeSheet> createState() => _EditTypeSheetState();
}

class _EditTypeSheetState extends State<EditTypeSheet> {
  late String? _key = widget.current;

  @override
  Widget build(BuildContext context) => GroupMeetingSheet(
    title: 'Change the type',
    children: [
      MeetingTypeGrid(
        types: widget.types,
        selectedKey: _key,
        onSelected: (type) => setState(() => _key = type.key),
      ),
      const SizedBox(height: 12),
      const AskAgainHint(),
      const SizedBox(height: 16),
      PrimaryPillButton(
        label: 'Save',
        showArrow: false,
        onPressed: _key == widget.current
            ? null
            : () => Navigator.pop(context, GroupMeetingChanges(typeKey: _key)),
      ),
    ],
  );
}
