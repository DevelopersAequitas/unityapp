import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ChatListTile extends StatelessWidget {
  final MemberListItem user;
  final Chat? chat;
  final VoidCallback onTap;

  const ChatListTile({
    super.key,
    required this.user,
    this.chat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const textPrimary = Color(0xFF0F172A);
    const textSecondary = Color(0xFF64748B);
    const textMuted = Color(0xFF94A3B8);
    const accentBlue = Color(0xFF3B82F6);

    final title = user.displayName;
    final subtitle =
        chat?.lastMessage?.content ??
        user.companyName ??
        user.city ??
        'Tap to message';
    final time = chat?.lastMessage?.formattedTime() ?? '';
    final unreadCount = chat?.unreadCount ?? 0;
    final hasUnread = unreadCount > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: AppAvatarSizes.large,
              backgroundColor: AppColor.primary.withValues(alpha: 0.1),
              backgroundImage:
                  (user.profilePhotoUrl != null &&
                      user.profilePhotoUrl!.isNotEmpty)
                  ? NetworkImage(user.profilePhotoUrl!)
                  : null,
              child:
                  (user.profilePhotoUrl == null ||
                      user.profilePhotoUrl!.isEmpty)
                  ? Text(
                      title.isNotEmpty ? title[0].toUpperCase() : '?',
                      style: AppTypography.headingMedium.withColor(
                        textSecondary,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.listTitle.semiBold.withColor(
                      textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.listSubtitle.withColor(textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (time.isNotEmpty)
                  Text(time, style: AppTypography.caption.withColor(textMuted)),
                if (hasUnread) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accentBlue,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: AppTypography.captionSmall.withColor(Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
