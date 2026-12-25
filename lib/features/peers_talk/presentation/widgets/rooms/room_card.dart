import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../discussion_status_label.dart';
import '../peer_avatar.dart';
import '../room_status_badge.dart';

/// The date for a scheduled room, otherwise its status.
String roomTimeLabel(BuildContext context, DiscussionRoomEntity room) {
  final date = room.startsAt;
  if (room.isLive) return 'LIVE';
  return date != null && room.status == 'scheduled'
      ? '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}'
      : discussionStatusLabel(room.status);
}

class RoomCard extends StatelessWidget {
  const RoomCard(this.room, {super.key, required this.onTap, this.onJoin});
  final DiscussionRoomEntity room;
  final VoidCallback? onTap;

  /// Goes straight in. Only shown for a live discussion this Peer may join.
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = AppTypography.bodySmall.copyWith(
      color: colors.onSurfaceVariant,
    );
    final host = room.host;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: room.isLive ? AppColor.primaryBlue : colors.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PeerAvatar(
                name: host?.name ?? room.name,
                photoUrl: host?.photoUrl,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, bounds) =>
                          _header(bounds.maxWidth, colors),
                    ),
                    if (host != null) Text(host.name, style: muted),
                    if (room.topic.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        room.topic,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    _footer(context, muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footer(BuildContext context, TextStyle style) {
    if (room.isLive) {
      final count = room.peopleCount;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          children: [
            Icon(Icons.headphones_outlined, size: 20, color: style.color),
            const SizedBox(width: 4),
            Expanded(
              child: Text(switch (count) {
                0 => 'Be the first one in',
                1 => '1 Peer inside',
                _ => '$count Peers inside',
              }, style: style),
            ),
            if (room.can('join'))
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColor.primaryBlue,
                  foregroundColor: AppColor.white,
                  minimumSize: const Size(72, 40),
                ),
                onPressed: onJoin,
                child: const Text('Join'),
              ),
          ],
        ),
      );
    }
    if (room.startsAt == null || room.status != 'scheduled') {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.calendar_today_outlined, size: 20, color: style.color),
          const SizedBox(width: 4),
          Expanded(child: Text(roomTimeLabel(context, room), style: style)),
        ],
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
      if (room.isLive)
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width * .5),
          child: const RoomStatusBadge('LIVE', live: true),
        )
      else
        Icon(Icons.chevron_right, size: 24, color: colors.onSurfaceVariant),
    ],
  );
}
