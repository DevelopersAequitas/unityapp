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

  @override
  Widget build(BuildContext context) {
    final Color blueAccent = const Color(0xFF3F51B5);
    final bool isUnread = !item.isRead;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUnread ? const Color(0xFFF0F3FF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Container
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isUnread ? Colors.white : const Color(0xFFF0F3FF),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.notifications_active,
                      color: blueAccent,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppTypography.bodyLarge.semiBold.copyWith(
                          color: AppColor.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.body,
                        style: AppTypography.bodyMedium.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatTime(item.createdAt),
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Unread dot
            if (isUnread)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
