import 'package:flutter/material.dart';
import '../../../domain/entities/discussion_history_entity.dart';
import '../../discussion_colors.dart';
import 'attendance_sheet.dart';

class HistoryRecordCard extends StatelessWidget {
  const HistoryRecordCard(this.record, {super.key});
  final DiscussionRecordEntity record;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final showList = record.attendees.isNotEmpty;
    final count = record.attendeeCount;
    final start = record.startedAt;
    final seconds = record.duration?.inSeconds;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      child: ListTile(
        visualDensity: VisualDensity.compact,
        onTap: showList
            ? () => showAttendanceSheet(context, record.attendees)
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: colors.accentFill,
          child: Icon(Icons.graphic_eq_rounded, color: colors.ink),
        ),
        title: Text(
          record.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (start != null)
              Text(
                '${MaterialLocalizations.of(context).formatMediumDate(start)} · ${TimeOfDay.fromDateTime(start).format(context)}',
              ),
            if (count != null)
              Text(
                count == 0
                    ? 'No other Peers joined'
                    : '$count ${count == 1 ? 'Peer' : 'Peers'} joined',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: colors.ink,
                ),
              ),
          ],
        ),
        trailing: showList
            ? const Icon(Icons.chevron_right)
            : seconds == null
            ? null
            : Text(
                '${seconds ~/ 60}m ${seconds % 60}s',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
      ),
    );
  }
}
