import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_typography.dart';

/// A Group Meeting invitation, as the server writes it into a direct message.
class TableInvite {
  static const String _prefix = 'Group Meeting • ';
  static final RegExp _link = RegExp(
    r'\npeersunity://group-meeting/table/([a-zA-Z0-9-]+)$',
  );

  final String tableId;
  final String title;
  final String body;

  const TableInvite({
    required this.tableId,
    required this.title,
    required this.body,
  });

  /// Null when [content] is an ordinary message.
  static TableInvite? tryParse(String content) {
    if (!content.startsWith(_prefix)) return null;
    final link = _link.firstMatch(content);
    if (link == null) return null;
    final lines = content.substring(_prefix.length, link.start).split('\n');
    return TableInvite(
      tableId: link.group(1)!,
      title: lines.first,
      body: lines.skip(1).join('\n').trim(),
    );
  }
}

class TableInviteCard extends StatelessWidget {
  final TableInvite invite;
  final Color textColor;

  const TableInviteCard({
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
            Icon(Icons.table_restaurant_outlined, size: 16, color: secondary),
            const SizedBox(width: 6),
            Text(
              'Group Meeting',
              style: AppTypography.bodySmall.copyWith(color: secondary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          invite.title,
          style: AppTypography.bodyLarge.copyWith(
            color: textColor,
            fontWeight: FontWeight.w600,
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
            AppRoutes.groupMeetingTable,
            arguments: invite.tableId,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: textColor,
            side: BorderSide(color: textColor.withValues(alpha: 0.35)),
            visualDensity: VisualDensity.compact,
          ),
          child: const Text('View table'),
        ),
      ],
    );
  }
}
