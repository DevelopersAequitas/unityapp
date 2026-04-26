import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_avatar.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_media_content.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class LeadershipMessageBubble extends StatelessWidget {
  final LeadershipMessage message;
  final bool isSelectionMode;
  final bool isSelected;

  const LeadershipMessageBubble({
    super.key,
    required this.message,
    required this.isSelectionMode,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMe = message.isMine;

    return GestureDetector(
      onLongPress: () => context.read<LeadershipChatBloc>().add(
        LeadershipSelectionModeToggled(message.id),
      ),
      onTap: () {
        if (isSelectionMode) {
          context.read<LeadershipChatBloc>().add(
            LeadershipMessageSelected(message.id),
          );
        }
      },
      child: Container(
        color: isSelected
            ? AppColor.primary.withOpacity(0.1)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          mainAxisAlignment: isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              LeadershipAvatar(url: message.senderProfilePhoto),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: isMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: Text(
                        message.senderName,
                        style: AppTypography.captionSmall.semiBold.withColor(
                          AppColor.primary,
                        ),
                      ),
                    ),
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFFE7FFDB) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: LeadershipMediaContent(message: message, isMe: isMe),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('h:mm a').format(message.createdAt.toLocal()),
                    style: AppTypography.captionSmall
                        .withColor(AppColor.textSecondary)
                        .copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
            if (isMe) const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
