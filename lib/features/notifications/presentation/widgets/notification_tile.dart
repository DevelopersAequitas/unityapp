import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

  String _formatDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd, MMM, yyyy').format(dt);
    } catch (_) {
      return iso;
    }
  }

  IconData _getIcon() {
    if (item.isMessage) return Icons.chat_bubble_outline_rounded;
    if (item.isMeetingNotification) return Icons.calendar_today_rounded;
    final type = item.type.toLowerCase();
    if (type.contains('connection')) return Icons.person_add_outlined;
    if (type.contains('circle')) return Icons.group_outlined;
    if (type.contains('business')) return Icons.business_center_outlined;
    if (type.contains('referral')) return Icons.card_giftcard_rounded;
    return Icons.notifications_none_rounded;
  }

  Color _getIconColor() {
    if (item.isMessage) return Colors.blue;
    if (item.isMeetingNotification) return Colors.orange;
    final type = item.type.toLowerCase();
    if (type.contains('connection')) return Colors.teal;
    if (type.contains('circle')) return Colors.purple;
    return AppColor.primary;
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = _getIconColor();

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : iconColor.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: item.isRead
                ? AppColor.cardBorder
                : iconColor.withValues(alpha: 0.1),
          ),
          boxShadow: item.isRead
              ? null
              : [
                  BoxShadow(
                    color: iconColor.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_getIcon(), color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: item.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatDate(item.createdAt),
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                        textAlign: TextAlign.right,
                      ),
                      if (!item.isRead) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: iconColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: AppTypography.bodySmall
                        .withColor(AppColor.textSecondary)
                        .copyWith(height: 1.3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
