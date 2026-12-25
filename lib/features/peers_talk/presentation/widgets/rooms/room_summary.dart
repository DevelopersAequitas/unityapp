import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../discussion_colors.dart';
import '../../discussion_status_label.dart';
import '../peer_avatar.dart';
import '../status_dot.dart';

class RoomSummary extends StatelessWidget {
  const RoomSummary(this.room, {super.key});
  final DiscussionRoomEntity room;
  @override
  Widget build(BuildContext c) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: DiscussionColors.of(c).panel,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          room.title,
          style: Theme.of(c).textTheme.titleLarge?.copyWith(
            color: DiscussionColors.of(c).ink,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (room.host case final host?) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              PeerAvatar(name: host.name, photoUrl: host.photoUrl, radius: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hosted by ${host.name}',
                  style: TextStyle(color: DiscussionColors.of(c).ink),
                ),
              ),
            ],
          ),
        ],
        if (room.topic.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            room.topic,
            style: TextStyle(color: DiscussionColors.of(c).muted, height: 1.35),
          ),
        ],
        const SizedBox(height: 12),
        Chip(
          avatar: room.isLive
              ? const Center(child: StatusDot(AppColor.success))
              : Icon(
                  Icons.schedule,
                  size: 20,
                  color: DiscussionColors.of(c).muted,
                ),
          label: Text(discussionStatusLabel(room.status)),
          visualDensity: VisualDensity.compact,
          backgroundColor: Theme.of(c).colorScheme.surface,
          side: BorderSide.none,
        ),
      ],
    ),
  );
}
