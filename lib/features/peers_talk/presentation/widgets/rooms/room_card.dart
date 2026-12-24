import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../discussion_status_label.dart';
import '../room_status_badge.dart';
import 'room_host.dart';

/// The date for a scheduled room, otherwise its status.
String roomTimeLabel(BuildContext context, DiscussionRoomEntity room) {
  final date = room.startsAt;
  if (room.isLive) return 'LIVE';
  return date != null && room.status == 'scheduled'
      ? '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}'
      : discussionStatusLabel(room.status);
}

class RoomCard extends StatelessWidget {
  const RoomCard(this.room, {super.key, required this.onTap});
  final DiscussionRoomEntity room;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = AppTypography.bodyLarge.copyWith(color: colors.onSurface);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, bounds) => _header(bounds.maxWidth, colors),
              ),
              if (room.startsAt != null && room.status == 'scheduled') ...[
                const SizedBox(height: 4),
                Text(
                  roomTimeLabel(context, room),
                  style: style.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              if (room.topic.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  room.topic,
                  style: style,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (room.host case final host?) ...[
                const SizedBox(height: 8),
                RoomHost(host, style: style),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(double width, ColorScheme colors) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          room.name,
          style: AppTypography.titleMedium.copyWith(color: colors.onSurface),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      const SizedBox(width: 8),
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width * .5),
        child: RoomStatusBadge(
          room.isLive ? 'LIVE' : discussionStatusLabel(room.status),
          live: room.isLive,
        ),
      ),
    ],
  );
}
