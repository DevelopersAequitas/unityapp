import 'package:flutter/material.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';

class ChatNotificationHelper {
  /// Shows a WhatsApp-style in‑app notification banner at the top of the
  /// current screen when a new chat message arrives while the app is open.
  static void showInAppChatNotificationBanner({
    required GlobalKey<NavigatorState> navigatorKey,
    required String title,
    required String body,
    String? chatId,
    String? userId,
    String? avatarUrl,
  }) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    final overlay = navigator.overlay;
    if (overlay == null) return;

    late OverlayEntry entry;

    // Play sound only if user has Notification Sound on.
    CoinNotificationDialog.playSoundOnly();

    entry = OverlayEntry(
      builder: (context) {
        final mediaQuery = MediaQuery.of(context);
        final topPadding = mediaQuery.padding.top + 8;

        return Positioned(
          top: topPadding,
          left: 8,
          right: 8,
          child: Material(
            color: Colors.transparent,
            child: Dismissible(
              key: UniqueKey(),
              direction: DismissDirection.horizontal,
              onDismissed: (_) {
                if (entry.mounted) {
                  entry.remove();
                }
              },
              child: GestureDetector(
                onTap: () {
                  if (entry.mounted) {
                    entry.remove();
                  }
                  _handleChatNotificationTap(
                    navigatorKey: navigatorKey,
                    chatId: chatId,
                    userId: userId,
                  );
                },
                child: AnimatedOpacity(
                  opacity: 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF075E54), // WhatsApp-style green
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: AppAvatarSizes.large,
                          backgroundColor: Colors.white24,
                          backgroundImage:
                              (avatarUrl != null && avatarUrl.isNotEmpty)
                              ? NetworkImage(avatarUrl)
                              : null,
                          child: (avatarUrl == null || avatarUrl.isEmpty)
                              ? Text(
                                  title.isNotEmpty
                                      ? title[0].toUpperCase()
                                      : '?',
                                  style: AppTypography.titleSmall.withColor(
                                    Colors.white,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'New message',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.captionSmall.withColor(
                                  Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyMedium
                                    .withColor(Colors.white)
                                    .semiBold,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.withColor(
                                  Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chat_bubble_rounded,
                          color: Colors.white70,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(entry);

    // Auto-dismiss a little after 3 seconds.
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (entry.mounted) {
        entry.remove();
      }
    });
  }

  /// Handles tapping the in‑app chat notification banner.
  static Future<void> _handleChatNotificationTap({
    required GlobalKey<NavigatorState> navigatorKey,
    String? chatId,
    String? userId,
  }) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    try {
      final chatService = ChatService();
      Chat? chat;

      // 1) If we have a chat id, try to find it.
      if (chatId != null && chatId.isNotEmpty) {
        final chats = await chatService.getChats(perPage: 200);
        chat = chats.firstWhere(
          (c) => c.id == chatId,
          orElse: () => Chat(
            id: '',
            user1Id: '',
            user2Id: '',
            unreadCount: 0,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
        if (chat.id.isEmpty) {
          chat = null;
        }
      }

      // 2) Fallback: create/fetch chat with userId.
      if (chat == null && userId != null && userId.isNotEmpty) {
        chat = await chatService.createOrGetChatWithUser(userId);
      }

      if (chat == null) return;

      await navigator.push(
        MaterialPageRoute(builder: (_) => ChatScreen(chat: chat!)),
      );
    } catch (_) {
      // Silently ignore navigation errors.
    }
  }
}
