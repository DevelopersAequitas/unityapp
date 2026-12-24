import 'package:flutter/material.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../peer_avatar.dart';

class RoomHost extends StatelessWidget {
  const RoomHost(this.host, {super.key, required this.style});
  final DiscussionHostEntity host;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      PeerAvatar(name: host.name, photoUrl: host.photoUrl, radius: 16),
      const SizedBox(width: 8),
      Expanded(child: Text(host.name, style: style)),
      const Icon(Icons.chevron_right_outlined),
    ],
  );
}
