import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../utils/group_meeting_format.dart';
import 'table_surfaces.dart';

/// A guest's answer: the times that suit, the sponsor answer when asked, and a note.
class ReplySheet extends StatefulWidget {
  final GroupMeetingEntity table;
  final bool accept;

  const ReplySheet._({required this.table, required this.accept});

  static Future<GroupMeetingReply?> show(
    BuildContext context, {
    required GroupMeetingEntity table,
    required bool accept,
  }) => TableSheet.show<GroupMeetingReply>(
    context,
    ReplySheet._(table: table, accept: accept),
  );

  @override
  State<ReplySheet> createState() => _ReplySheetState();
}

class _ReplySheetState extends State<ReplySheet> {
  final TextEditingController _note = TextEditingController();
  late final List<GroupMeetingTimeEntity> _times =
      widget.table.status == GroupMeetingStatus.open
      ? widget.table.upcomingTimes
      : const [];
  late final Set<String> _timeIds = {if (_times.length == 1) _times.first.id};

  bool get _ready => _times.isEmpty || _timeIds.isNotEmpty;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _send({bool? sponsor}) => Navigator.pop(
    context,
    GroupMeetingReply(
      accept: widget.accept,
      timeIds: _timeIds.toList(),
      sponsor: sponsor,
      note: _note.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final table = widget.table;
    final isAskedToSponsor =
        table.mySponsorStatus != GroupMeetingSponsorStatus.none;
    final hint = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return TableSheet(
      title: widget.accept ? 'Accept your seat' : "Can't make it?",
      children: [
        if (widget.accept && _times.isNotEmpty) ...[
          Text(
            _times.length == 1 ? 'Offered time' : 'Which times suit you?',
            style: hint,
          ),
          const SizedBox(height: 8),
          for (final time in _times)
            TableOption(
              label: GroupMeetingFormat.dateTime(time.startsAt),
              selected: _timeIds.contains(time.id),
              multiple: true,
              onTap: () => setState(() {
                if (!_timeIds.remove(time.id)) _timeIds.add(time.id);
              }),
            ),
        ],
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: tableInputDecoration(
            context,
            widget.accept
                ? 'Note to the host (optional)'
                : 'Tell the host why (optional)',
          ),
        ),
        const SizedBox(height: 16),
        if (!widget.accept)
          PrimaryPillButton(
            label: 'Decline',
            showArrow: false,
            onPressed: _send,
          )
        else if (isAskedToSponsor) ...[
          Text(
            '${table.host.name} asked if you would sponsor the bill.',
            style: hint,
          ),
          const SizedBox(height: 10),
          PrimaryPillButton(
            label: 'Accept and sponsor',
            showArrow: false,
            onPressed: _ready ? () => _send(sponsor: true) : null,
          ),
          const SizedBox(height: 10),
          PrimaryPillButton(
            label: 'Accept without sponsoring',
            showArrow: false,
            isOutlined: true,
            onPressed: _ready ? () => _send(sponsor: false) : null,
          ),
        ] else
          PrimaryPillButton(
            label: 'Accept seat',
            showArrow: false,
            onPressed: _ready ? _send : null,
          ),
      ],
    );
  }
}
