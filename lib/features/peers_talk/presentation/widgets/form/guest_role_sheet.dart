import 'package:flutter/material.dart';
import '../../../../peers/domain/entities/peer_entity.dart';
import '../../../domain/entities/discussion_guest_entity.dart';
import '../../discussion_sheet.dart';
import '../peer_avatar.dart';
import 'guest_role_option.dart';

String guestRoleLabel(DiscussionGuestRole role) => switch (role) {
  DiscussionGuestRole.listener => 'Listener',
  DiscussionGuestRole.speaker => 'Speaker',
  DiscussionGuestRole.moderator => 'Moderator',
};

(String, IconData) _details(DiscussionGuestRole role) => switch (role) {
  DiscussionGuestRole.listener => (
    'Invite them to listen.',
    Icons.headphones_outlined,
  ),
  DiscussionGuestRole.speaker => (
    'Invite them to speak.',
    Icons.mic_none_outlined,
  ),
  DiscussionGuestRole.moderator => (
    'Let them help run the GD.',
    Icons.shield_outlined,
  ),
};

/// Anyone can listen to a public GD, so only private ones offer Listener.
Future<DiscussionGuestRole?> showGuestRoleSheet(
  BuildContext context,
  PeerEntity peer, {
  required DiscussionGuestRole? selected,
  required bool isPrivate,
}) => discussionSheet<DiscussionGuestRole>(
  context: context,
  builder: (context) => ListView(
    shrinkWrap: true,
    children: [
      ListTile(
        leading: PeerAvatar(
          name: peer.displayName,
          photoUrl: peer.profilePhotoUrl,
        ),
        title: Text(peer.displayName),
        subtitle: Text(
          isPrivate
              ? 'Choose how to invite this Peer.'
              : 'Choose their role in this GD.',
        ),
      ),
      for (final role in DiscussionGuestRole.values)
        if (isPrivate || role != DiscussionGuestRole.listener)
          GuestRoleOption(
            label: guestRoleLabel(role),
            hint: _details(role).$1,
            icon: _details(role).$2,
            selected: role == selected,
            onTap: () => Navigator.pop(context, role),
          ),
    ],
  ),
);
