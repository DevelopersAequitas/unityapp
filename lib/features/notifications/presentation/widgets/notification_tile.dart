import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/utils/date_time_utils.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/notification_item.dart';

class NotificationTile extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const NotificationTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
  });

  String _formatTime(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '';
    try {
      final dt = DateTimeUtils.parseToUtc(iso).toLocal();
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  IconData _getIconData(NotificationItem item) {
    final type = item.type.toLowerCase();
    final notificationType = (item.payload['notification_type'] ?? '').toString().toLowerCase();
    final activityType = (item.payload['activity_type'] ?? '').toString().toLowerCase();
    final notifiableType = (item.payload['notifiable_type'] ?? '').toString().toLowerCase();
    final action = (item.payload['action'] ?? '').toString().toLowerCase();
    final entityType = (item.payload['entity_type'] ?? '').toString().toLowerCase();
    final category = (item.payload['category'] ?? '').toString().toLowerCase();

    bool matches(String keyword) =>
        type.contains(keyword) ||
        notificationType.contains(keyword) ||
        activityType.contains(keyword) ||
        notifiableType.contains(keyword) ||
        action.contains(keyword) ||
        entityType.contains(keyword) ||
        category.contains(keyword);

    if (matches('message') || matches('chat')) {
      return Icons.chat_bubble_outline_rounded;
    }
    if (matches('meeting') || matches('p2p')) {
      return Icons.videocam_outlined;
    }
    if (matches('circle')) {
      return Icons.groups_outlined;
    }
    if (matches('business_deal') || matches('deal')) {
      return Icons.handshake_outlined;
    }
    if (matches('requirement')) {
      return Icons.assignment_outlined;
    }
    if (matches('referral')) {
      return Icons.campaign_outlined;
    }
    if (matches('testimonial')) {
      return Icons.star_outline_rounded;
    }
    if (matches('connection') || matches('follow') || matches('peer') || matches('recommend')) {
      return Icons.person_add_outlined;
    }
    return Icons.notifications_none_rounded;
  }

  Color _getIconColor(NotificationItem item, Color primaryColor) {
    final type = item.type.toLowerCase();
    final notificationType = (item.payload['notification_type'] ?? '').toString().toLowerCase();
    final activityType = (item.payload['activity_type'] ?? '').toString().toLowerCase();
    final notifiableType = (item.payload['notifiable_type'] ?? '').toString().toLowerCase();
    final action = (item.payload['action'] ?? '').toString().toLowerCase();
    final entityType = (item.payload['entity_type'] ?? '').toString().toLowerCase();
    final category = (item.payload['category'] ?? '').toString().toLowerCase();

    bool matches(String keyword) =>
        type.contains(keyword) ||
        notificationType.contains(keyword) ||
        activityType.contains(keyword) ||
        notifiableType.contains(keyword) ||
        action.contains(keyword) ||
        entityType.contains(keyword) ||
        category.contains(keyword);

    if (matches('message') || matches('chat')) {
      return const Color(0xFF0EA5E9); // Teal / Sky Blue
    }
    if (matches('meeting') || matches('p2p')) {
      return const Color(0xFF6366F1); // Indigo / Purple
    }
    if (matches('circle')) {
      return const Color(0xFFF59E0B); // Amber / Orange
    }
    if (matches('business_deal') || matches('deal')) {
      return const Color(0xFF10B981); // Green
    }
    if (matches('requirement')) {
      return const Color(0xFFF97316); // Deep Orange
    }
    if (matches('referral')) {
      return const Color(0xFF8B5CF6); // Violet / Purple
    }
    if (matches('testimonial')) {
      return const Color(0xFFEAB308); // Gold / Yellow
    }
    if (matches('connection') || matches('follow') || matches('peer') || matches('recommend')) {
      return const Color(0xFF06B6D4); // Cyan
    }
    return primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = AppColor.primary;
    final iconColor = _getIconColor(item, primaryColor);
    final iconData = _getIconData(item);
    final bool isUnread = !item.isRead;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isUnread ? primaryColor.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnread
              ? primaryColor.withOpacity(0.15)
              : Colors.black.withOpacity(0.04),
          width: isUnread ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isUnread
                ? primaryColor.withOpacity(0.04)
                : Colors.black.withOpacity(0.01),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Stack(
              children: [
                // Left subtle color bar for unread status
                if (isUnread)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          bottomLeft: Radius.circular(16),
                        ),
                      ),
                    ),
                   ),
                // Red status dot in bottom right corner for unread status
                if (isUnread)
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon container with soft background hue
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: iconColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            iconData,
                            color: iconColor,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Text content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: AppTypography.bodyLarge.bold.copyWith(
                                      color: isUnread
                                          ? AppColor.textPrimary
                                          : AppColor.textPrimary.withOpacity(0.8),
                                      fontSize: 14.5,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatTime(item.createdAt),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColor.textSecondary.withOpacity(0.7),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isUnread
                                    ? AppColor.textSecondary
                                    : AppColor.textSecondary.withOpacity(0.7),
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
