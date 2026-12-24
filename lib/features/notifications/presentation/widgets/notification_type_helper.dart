import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

class NotificationBadgeConfig {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final IconData fallbackIcon;

  const NotificationBadgeConfig({
    required this.icon,
    required this.backgroundColor,
    this.iconColor = Colors.white,
    this.fallbackIcon = Icons.notifications_none_rounded,
  });
}

class NotificationTypeHelper {
  NotificationTypeHelper._();

  static NotificationBadgeConfig getBadgeConfig(String type, String category) {
    final t = type.toLowerCase().trim();
    final c = category.toLowerCase().trim();

    if (t.startsWith('group_meeting')) {
      return const NotificationBadgeConfig(
        icon: Icons.table_restaurant_rounded,
        backgroundColor: AppColor.primaryBlue,
        fallbackIcon: Icons.table_restaurant_outlined,
      );
    }
    if (t.contains('deactivat') || c.contains('deactivat')) {
      return const NotificationBadgeConfig(
        icon: Icons.block_rounded,
        backgroundColor: Color(0xFFEF4444), // Red
        fallbackIcon: Icons.block_rounded,
      );
    }
    if (t.contains('connection_accepted') || c.contains('connection_accepted')) {
      return const NotificationBadgeConfig(
        icon: Icons.check_rounded,
        backgroundColor: Color(0xFF10B981), // Emerald green
        fallbackIcon: Icons.people_outline_rounded,
      );
    }
    if (t.contains('ask') || c.contains('ask') || t.contains('requirement')) {
      return const NotificationBadgeConfig(
        icon: Icons.handshake_rounded,
        backgroundColor: Color(0xFF0284C7),
        fallbackIcon: Icons.handshake_outlined,
      );
    }
    if (t.contains('connection_request') || t.contains('request') || c.contains('connection_request')) {
      return const NotificationBadgeConfig(
        icon: Icons.person_add_alt_1_rounded,
        backgroundColor: Color(0xFF2563EB), // Royal blue
        fallbackIcon: Icons.person_add_outlined,
      );
    }
    if (t.contains('profile_view') || c.contains('profile_view') || t.contains('viewed')) {
      return const NotificationBadgeConfig(
        icon: Icons.visibility_rounded,
        backgroundColor: Color(0xFF7C3AED), // Violet
        fallbackIcon: Icons.visibility_outlined,
      );
    }
    if (t.contains('follow') || c.contains('follow')) {
      return const NotificationBadgeConfig(
        icon: Icons.person_add_rounded,
        backgroundColor: Color(0xFF059669), // Green
        fallbackIcon: Icons.person_outline_rounded,
      );
    }
    if (t.contains('new_post') || t.contains('post_created') || c.contains('post')) {
      return const NotificationBadgeConfig(
        icon: Icons.description_rounded,
        backgroundColor: Color(0xFF3B82F6), // Blue
        fallbackIcon: Icons.article_outlined,
      );
    }
    if (t.contains('like') || c.contains('like')) {
      return const NotificationBadgeConfig(
        icon: Icons.favorite_rounded,
        backgroundColor: Color(0xFFE11D48), // Rose pink
        fallbackIcon: Icons.favorite_border_rounded,
      );
    }
    if (t.contains('comment') || c.contains('comment')) {
      return const NotificationBadgeConfig(
        icon: Icons.chat_bubble_rounded,
        backgroundColor: Color(0xFF0284C7), // Sky blue
        fallbackIcon: Icons.chat_bubble_outline_rounded,
      );
    }
    if (t.contains('mention') || c.contains('mention')) {
      return const NotificationBadgeConfig(
        icon: Icons.alternate_email_rounded,
        backgroundColor: Color(0xFF8B5CF6), // Purple
        fallbackIcon: Icons.alternate_email_rounded,
      );
    }
    if (t.contains('announcement') || t.contains('event') || c.contains('announcement')) {
      return const NotificationBadgeConfig(
        icon: Icons.campaign_rounded,
        backgroundColor: Color(0xFFF43F5E), // Coral
        fallbackIcon: Icons.campaign_outlined,
      );
    }

    return const NotificationBadgeConfig(
      icon: Icons.notifications_rounded,
      backgroundColor: AppColor.primaryBlue,
      fallbackIcon: Icons.notifications_none_rounded,
    );
  }

  static String formatTimeAgo(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = now.difference(date);

    // Match the Today / Yesterday / Earlier group headers: relative time
    // only within today, clock time for yesterday, a date for older items.
    final local = date.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final dayDiff =
        today.difference(DateTime(local.year, local.month, local.day)).inDays;

    if (dayDiff <= 0) {
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
      return '${difference.inHours}h ago';
    }
    if (dayDiff == 1) return _clockTime(local);
    if (local.year == now.year) {
      return '${local.day} ${_monthName(local.month)}';
    }
    return '${local.day} ${_monthName(local.month)} ${local.year % 100}';
  }

  static String _clockTime(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  static String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (month >= 1 && month <= 12) return months[month - 1];
    return '';
  }

  static String formatGroupDate(DateTime? date) {
    if (date == null) return 'Earlier';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final local = date.toLocal();
    final itemDate = DateTime(local.year, local.month, local.day);
    final diff = today.difference(itemDate).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return 'Earlier';
  }

  static String formatHeaderDateString(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day} ${_monthName(local.month)} ${local.year}';
  }
}
