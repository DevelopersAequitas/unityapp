import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/notifications/domain/entities/notification_item.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/circle_join_requests_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/screen/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/services/chat_service.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';
import '../widgets/notification_tile.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    context.read<NotificationBloc>().add(FetchNotificationsEvent());
  }

  Future<void> _openTarget(NotificationItem item) async {
    final itemType = item.type;
    final payload = item.payload;
    final data = payload['data'] is Map<String, dynamic> ? payload['data'] : <String, dynamic>{};

    // Mark as read immediately when opened
    context.read<NotificationBloc>().add(MarkNotificationAsReadEvent(item.id));

    if (item.isMessage) {
      final sender = payload['sender'];
      final chatId = payload['chat_id']?.toString();
      final senderId = (sender is Map<String, dynamic> ? sender['id']?.toString() : null) ?? payload['user_id']?.toString();

      if (chatId == null && senderId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid chat data')),
          );
        }
        return;
      }

      // Show a loader if we need to fetch chat details
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      try {
        final chatService = ChatService();
        Chat? chat;

        if (chatId != null && chatId.isNotEmpty) {
          final chats = await chatService.getChats(perPage: 100);
          for (final c in chats) {
            if (c.id == chatId) {
              chat = c;
              break;
            }
          }
        }

        if (chat == null && senderId != null && senderId.isNotEmpty) {
          chat = await chatService.createOrGetChatWithUser(senderId);
        }

        if (mounted) {
          Navigator.pop(context); // Close loader
          if (chat != null) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChatScreen(chat: chat!)),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open chat')),
            );
          }
        }
      } catch (e) {
        if (mounted) Navigator.pop(context); // Close loader
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error opening chat: $e')),
          );
        }
      }
      return;
    }

    final activityType = (data['activity_type']?.toString() ?? payload['activity_type']?.toString() ?? '').trim().toLowerCase();
    final notificationType = (payload['notification_type']?.toString() ?? '').trim().toLowerCase();
    final notifiableType = (payload['notifiable_type']?.toString() ?? '').trim().toLowerCase();
    final itemTypeLower = itemType.toLowerCase();

    Widget? target;

    // Direct match for meeting types
    if (notificationType.contains('meeting') ||
        itemTypeLower.contains('meeting') ||
        notifiableType.contains('meeting') ||
        activityType.contains('meeting') ||
        itemTypeLower.contains('p2p')) {
      target = const MeetingScheduleScreen();
    } 
    // Direct match for circle types
    else if (notificationType.contains('circle') ||
               itemTypeLower.contains('circle') ||
               notifiableType.contains('circle') ||
               activityType.contains('circle')) {
      target = const CircleJoinRequestsScreen(initialTab: 1);
    } 
    // Match by activity_type
    else {
      if (activityType.contains('business_deal') || itemTypeLower.contains('business_deal')) {
        target = const BusinessDealsScreen(initialTab: 1);
      } else if (activityType.contains('testimonial') || itemTypeLower.contains('testimonial')) {
        target = const TestimonialsScreen();
      } else if (activityType.contains('referral') || itemTypeLower.contains('referral')) {
        target = const ReferralsScreen();
      } else if (activityType.contains('requirement') || itemTypeLower.contains('requirement')) {
        target = const MyRequirementsScreen();
      } else if (activityType.contains('visitor') || itemTypeLower.contains('visitor')) {
        target = const RegisterVisitorHistoryScreen();
      }
    }

    if (target != null && mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => target!));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open details for this notification')),
      );
    }
  }

  void _showMarkAsReadOptions(NotificationItem item) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.done_all, color: Colors.green),
              title: const Text('Mark as Read'),
              onTap: () {
                Navigator.pop(context);
                context.read<NotificationBloc>().add(MarkNotificationAsReadEvent(item.id));
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.red),
              title: const Text('Close'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        title: Text(
          'Notifications',
          style: AppTypography.title.withColor(AppColor.textHeading),
        ),
      ),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (context, state) {
          if (state is NotificationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is NotificationLoading && state is! NotificationsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is NotificationError && state is! NotificationsLoaded) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Could not load notifications', style: AppTypography.titleSmall),
                  const SizedBox(height: 8),
                  Text(state.message, style: AppTypography.bodySmall, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
                ],
              ),
            );
          }

          if (state is NotificationsLoaded) {
            final items = state.notifications;
            if (items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('No notifications yet', style: AppTypography.titleSmall),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => _fetch(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return NotificationTile(
                    item: item,
                    onTap: () => _openTarget(item),
                    onLongPress: () => _showMarkAsReadOptions(item),
                  );
                },
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
