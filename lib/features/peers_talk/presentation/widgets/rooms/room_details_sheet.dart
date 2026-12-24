import 'package:flutter/material.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../discussion_action_style.dart';
import '../../discussion_sheet.dart';
import 'room_summary.dart';

enum RoomDetailsAction { share, join, start, reminder, edit, cancel }

Future<RoomDetailsAction?> showRoomDetailsSheet(
  BuildContext context,
  DiscussionRoomEntity room, {
  required bool hosted,
}) => discussionSheet<RoomDetailsAction>(
  context: context,
  builder: (_) => RoomDetailsSheet(room, hosted: hosted),
);

class RoomDetailsSheet extends StatelessWidget {
  const RoomDetailsSheet(this.room, {super.key, required this.hosted});
  final DiscussionRoomEntity room;
  final bool hosted;

  @override
  Widget build(BuildContext context) {
    final closed = room.isClosed;
    final isHost = hosted || room.can('start') || room.can('end');
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          RoomSummary(room),
          const SizedBox(height: 12),
          if (!closed && room.scope == 'public')
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share GD'),
              subtitle: const Text('Send a link to this GD.'),
              onTap: () => Navigator.pop(context, RoomDetailsAction.share),
            ),
          if (closed)
            const Text('This GD has ended. Find it in History.')
          else if (room.isLive && room.can('join'))
            FilledButton(
              style: discussionActionStyle,
              onPressed: () => Navigator.pop(context, RoomDetailsAction.join),
              child: Text(isHost ? 'Back to GD' : 'Join GD'),
            )
          else if (room.can('start'))
            FilledButton(
              style: discussionActionStyle,
              onPressed: () => Navigator.pop(context, RoomDetailsAction.start),
              child: const Text('Start GD'),
            )
          else if (room.status == 'idle' && !room.isGlobal)
            const Text('Waiting for the host to start.'),
          if (!closed && (room.can('reminder') || room.hasReminder))
            OutlinedButton(
              onPressed: () =>
                  Navigator.pop(context, RoomDetailsAction.reminder),
              child: Text(room.hasReminder ? 'Remove reminder' : 'Remind me'),
            ),
          if (!closed && (hosted || room.can('edit') || room.can('update')))
            TextButton(
              onPressed: () => Navigator.pop(context, RoomDetailsAction.edit),
              child: const Text('Edit GD'),
            ),
          if (!closed &&
              (room.can('cancel') ||
                  hosted &&
                      !room.isGlobal &&
                      const ['idle', 'scheduled'].contains(room.status)))
            TextButton(
              onPressed: () => Navigator.pop(context, RoomDetailsAction.cancel),
              child: const Text('Cancel GD'),
            ),
        ],
      ),
    );
  }
}
