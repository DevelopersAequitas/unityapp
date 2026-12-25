import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_typography.dart';

/// A Group Meeting invitation, as the server writes it into a direct message.
class GroupMeetingInvite {
  static const String _tablePrefix = 'Table • ';
  static const String _legacyPrefix = 'Group Meeting • ';

  /// The first invitations had an extra `table/` in the link.
  static final RegExp _link = RegExp(
    r'\npeersunity://group-meeting/(?:table/)?([a-zA-Z0-9-]+)$',
  );

  final String meetingId;
  final String title;
  final String body;

  const GroupMeetingInvite({
    required this.meetingId,
    required this.title,
    required this.body,
  });

  /// Null when [content] is an ordinary message.
  static GroupMeetingInvite? tryParse(String content) {
    final prefix = content.startsWith(_tablePrefix)
        ? _tablePrefix
        : content.startsWith(_legacyPrefix)
        ? _legacyPrefix
        : null;
    if (prefix == null) return null;
    final link = _link.firstMatch(content);
    if (link == null) return null;
    final lines = content.substring(prefix.length, link.start).split('\n');
    return GroupMeetingInvite(
      meetingId: link.group(1)!,
      title: lines.first,
      body: lines.skip(1).join('\n').trim(),
    );
  }
}

class GroupMeetingInviteCard extends StatelessWidget {
  final GroupMeetingInvite invite;
  final Color textColor;

  const GroupMeetingInviteCard({
    super.key,
    required this.invite,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = textColor.withValues(alpha: 0.75);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_outlined, size: 16, color: secondary),
            const SizedBox(width: 6),
            Text(
              'Table',
              style: AppTypography.bodySmall.copyWith(color: secondary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          invite.title,
          style: AppTypography.bodyLarge.copyWith(
            color: textColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (invite.body.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            invite.body,
            style: AppTypography.bodyMedium.copyWith(
              color: textColor,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: () => Navigator.pushNamed(
            context,
            AppRoutes.groupMeeting,
            arguments: invite.meetingId,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: textColor,
            side: BorderSide(color: textColor.withValues(alpha: 0.35)),
            visualDensity: VisualDensity.compact,
          ),
          child: const Text('View Table'),
        ),
      ],
    );
  }
}
