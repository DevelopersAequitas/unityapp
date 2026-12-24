import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_choice_chips.dart';
import '../group_meeting_surfaces.dart';
import 'group_meeting_sheet.dart';

/// Declining always comes with a reason, which only the host sees.
class DeclineSheet extends StatefulWidget {
  final GroupMeetingEntity meeting;

  const DeclineSheet._({required this.meeting});

  static Future<GroupMeetingReply?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
  ) => GroupMeetingSheet.show<GroupMeetingReply>(
    context,
    DeclineSheet._(meeting: meeting),
  );

  @override
  State<DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<DeclineSheet> {
  final TextEditingController _own = TextEditingController();
  String? _picked;

  bool get _isOwn => _picked == GroupMeetingFormat.otherReason;

  String get _reason => _isOwn ? _own.text.trim() : _picked ?? '';

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GroupMeetingSheet(
    title: "Can't make it?",
    children: [
      Text(
        'Tell ${widget.meeting.host.name} why. Other guests do not see it.',
        style: AppTypography.bodyMedium.copyWith(
          color: PlannerPalette.of(context).textSecondary,
        ),
      ),
      const SizedBox(height: 16),
      GroupMeetingChoiceChips(
        options: {
          for (final reason in GroupMeetingFormat.declineReasons)
            reason: reason,
        },
        selected: _picked,
        onSelected: (reason) => setState(() => _picked = reason),
      ),
      if (_isOwn) ...[
        const SizedBox(height: 16),
        TextField(
          controller: _own,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: groupMeetingInputDecoration(context, 'Your reason'),
        ),
      ],
      const SizedBox(height: 24),
      PrimaryPillButton(
        label: 'Decline invitation',
        showArrow: false,
        onPressed: _reason.length < 3
            ? null
            : () => Navigator.pop(
                context,
                GroupMeetingReply(accept: false, note: _reason),
              ),
      ),
    ],
  );
}
