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

/// Accepting: the times that suit, the food or drink, and the sponsor answer
/// when the host asked for one.
class AcceptSheet extends StatefulWidget {
  final GroupMeetingEntity meeting;

  const AcceptSheet._({required this.meeting});

  static Future<GroupMeetingReply?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
  ) => GroupMeetingSheet.show<GroupMeetingReply>(
    context,
    AcceptSheet._(meeting: meeting),
  );

  @override
  State<AcceptSheet> createState() => _AcceptSheetState();
}

class _AcceptSheetState extends State<AcceptSheet> {
  final TextEditingController _note = TextEditingController();
  late final List<GroupMeetingTimeEntity> _times =
      widget.meeting.status == GroupMeetingStatus.open
      ? widget.meeting.upcomingTimes
      : const [];
  late final List<GroupMeetingChoice> _choices =
      widget.meeting.type?.options ?? const [];
  late final Set<String> _timeIds = {if (_times.length == 1) _times.first.id};

  /// An earlier choice is kept only while it is still offered.
  late String? _choice = _choices.contains(widget.meeting.myChoice)
      ? widget.meeting.myChoice?.key
      : null;

  bool get _ready =>
      (_times.isEmpty || _timeIds.isNotEmpty) &&
      (_choices.isEmpty || _choice != null);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _send({bool? sponsor}) => Navigator.pop(
    context,
    GroupMeetingReply(
      accept: true,
      timeIds: _timeIds.toList(),
      choice: _choice,
      sponsor: sponsor,
      note: _note.text,
    ),
  );

  void _toggleTime(String id) => setState(() {
    if (!_timeIds.remove(id)) _timeIds.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final meeting = widget.meeting;
    return GroupMeetingSheet(
      title: 'Accept the invitation',
      children: [
        if (_times.isNotEmpty) ...[
          _Label(_times.length == 1 ? 'Offered time' : 'Which times suit you?'),
          for (final time in _times)
            GroupMeetingOption(
              label: GroupMeetingFormat.dateTime(time.startsAt),
              selected: _timeIds.contains(time.id),
              multiple: true,
              onTap: () => _toggleTime(time.id),
            ),
          const SizedBox(height: 8),
        ],
        if (_choices.isNotEmpty) ...[
          _Label(meeting.type!.question),
          GroupMeetingChoiceChips(
            options: {for (final c in _choices) c.key: c.label},
            selected: _choice,
            onSelected: (key) => setState(() => _choice = key),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: groupMeetingInputDecoration(
            context,
            'Note to the host, such as an allergy (optional)',
          ),
        ),
        const SizedBox(height: 16),
        if (meeting.mySponsorStatus != GroupMeetingSponsorStatus.none) ...[
          _Label('${meeting.host.name} asked if you would sponsor the bill.'),
          PrimaryPillButton(
            label: 'Accept and sponsor',
            showArrow: false,
            onPressed: _ready ? () => _send(sponsor: true) : null,
          ),
          const SizedBox(height: 12),
          PrimaryPillButton(
            label: 'Accept without sponsoring',
            showArrow: false,
            isOutlined: true,
            onPressed: _ready ? () => _send(sponsor: false) : null,
          ),
        ] else
          PrimaryPillButton(
            label: 'Accept invitation',
            showArrow: false,
            onPressed: _ready ? _send : null,
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: AppTypography.bodyMedium.copyWith(
        color: PlannerPalette.of(context).textPrimary,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
