import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/notifications/domain/entities/notification_item.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_join_requests_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/features/peers/presentation/screens/my_peers_screen.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/screen/circle_group_chat_screen.dart';
import 'package:unity/screen/circle_leadership_chat_screen.dart';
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
    final data = payload['data'] is Map<String, dynamic>
        ? payload['data']
        : <String, dynamic>{};

    final activityType =
        (data['activity_type']?.toString() ??
                payload['activity_type']?.toString() ??
                '')
            .trim()
            .toLowerCase();
    final notificationType = (payload['notification_type']?.toString() ?? '')
        .trim()
        .toLowerCase();
    final notifiableType = (payload['notifiable_type']?.toString() ?? '')
        .trim()
        .toLowerCase();
    final itemTypeLower = itemType.toLowerCase();

    // Mark as read immediately when opened
    if (item.isMessage) {
      final chatId = payload['chat_id']?.toString();
      if (chatId != null) {
        context.read<NotificationBloc>().add(
          MarkNotificationsByChatIdEvent(chatId),
        );
      } else {
        context.read<NotificationBloc>().add(
          MarkNotificationAsReadEvent(item.id),
        );
      }
    } else {
      context.read<NotificationBloc>().add(
        MarkNotificationAsReadEvent(item.id),
      );
    }

    Widget? target;

    // Check if it's a circle-related message
    final circleId = data['circle_id']?.toString() ?? payload['circle_id']?.toString();
    
    if (item.isMessage && circleId != null && circleId.isNotEmpty) {
      final circleName = data['circle_name']?.toString() ?? payload['circle_name']?.toString() ?? 'Circle';
      
      final isLeadership = notificationType.contains('leadership') ||
          itemTypeLower.contains('leadership') ||
          notifiableType.contains('leadership') ||
          activityType.contains('leadership') ||
          data['chat_type']?.toString().toLowerCase() == 'leadership' ||
          payload['chat_type']?.toString().toLowerCase() == 'leadership';

      if (isLeadership) {
        target = CircleLeadershipChatScreen(
          circle: CircleModel(
            id: circleId,
            name: circleName,
            tagline: '', bannerColor: '', icon: '', memberCount: 0, activityFrequency: '', description: '', activities: const [], members: const [], leaders: const [],
          ),
        );
      } else {
        target = CircleGroupChatScreen(
          circle: CircleModel(
            id: circleId,
            name: circleName,
            tagline: '', bannerColor: '', icon: '', memberCount: 0, activityFrequency: '', description: '', activities: const [], members: const [], leaders: const [],
          ),
        );
      }
    }
    else if (item.isMessage) {
      final sender = payload['sender'];
      final chatId = payload['chat_id']?.toString();
      final senderId =
          (sender is Map<String, dynamic> ? sender['id']?.toString() : null) ??
          payload['user_id']?.toString();

      if (chatId == null && senderId == null) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Invalid chat data')));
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
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
        }
      }
      return;
    }
    // Direct match for meeting types
    else if (notificationType.contains('meeting') ||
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
    // Direct match for connection/follow types
    else if (notificationType.contains('connection') ||
        itemTypeLower.contains('connection') ||
        notifiableType.contains('connection') ||
        activityType.contains('connection') ||
        notificationType.contains('follow') ||
        itemTypeLower.contains('follow') ||
        activityType.contains('follow')) {
      target = const MyPeersScreen(openRequests: true);
    }
    // Match by activity_type
    else {
      if (activityType.contains('business_deal') ||
          itemTypeLower.contains('business_deal')) {
        target = const BusinessDealsScreen(initialTab: 1);
      } else if (activityType.contains('testimonial') ||
          itemTypeLower.contains('testimonial')) {
        target = const TestimonialsScreen();
      } else if (activityType.contains('referral') ||
          itemTypeLower.contains('referral')) {
        target = const ReferralsScreen();
      } else if (activityType.contains('requirement') ||
          itemTypeLower.contains('requirement')) {
        target = const MyRequirementsScreen();
      } else if (activityType.contains('visitor') ||
          itemTypeLower.contains('visitor')) {
        target = const RegisterVisitorHistoryScreen();
      }
    }

    if (target != null && mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => target!));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open details for this notification'),
        ),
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
                context.read<NotificationBloc>().add(
                  MarkNotificationAsReadEvent(item.id),
                );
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return SharedAppBar(titleText: 'Notification', isTransparent: true);
  }

  Map<String, List<NotificationItem>> _groupNotificationsByDate(
    List<NotificationItem> items,
  ) {
    final Map<String, List<NotificationItem>> grouped = {};
    for (final item in items) {
      final dateStr = _formatHeaderDate(item.createdAt);
      if (!grouped.containsKey(dateStr)) {
        grouped[dateStr] = [];
      }
      grouped[dateStr]!.add(item);
    }
    return grouped;
  }

  String _formatHeaderDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return 'Recent';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd-MMM-yyyy').format(dt);
    } catch (_) {
      return 'Recent';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _buildAppBar(context),
        body: BlocConsumer<NotificationBloc, NotificationState>(
          listener: (context, state) {
            if (state is NotificationActionSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColor.primary,
                ),
              );
            } else if (state is NotificationActionError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Colors.redAccent,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is NotificationLoading && state is! NotificationsLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is NotificationError && state is! NotificationsLoaded) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Could not load notifications',
                        style: AppTypography.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.message,
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _fetch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is NotificationsLoaded) {
              final items = state.notifications;
              if (items.isEmpty) {
                return _buildEmptyState();
              }

              final grouped = _groupNotificationsByDate(items);
              final dates = grouped.keys.toList();

              return RefreshIndicator(
                onRefresh: () async => _fetch(),
                color: AppColor.primary,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: dates.length,
                  itemBuilder: (context, dateIndex) {
                    final date = dates[dateIndex];
                    final dateItems = grouped[date]!;
                    final isFirst = dateIndex == 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                date,
                                style: AppTypography.bodyLarge.bold.copyWith(
                                  color: AppColor.textPrimary,
                                  fontSize: 18,
                                ),
                              ),
                              if (isFirst)
                                GestureDetector(
                                  onTap: () {
                                    context.read<NotificationBloc>().add(
                                      ClearAllNotificationsEvent(),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.done_all,
                                        size: 18,
                                        color: Color(0xFF3F51B5),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Clear All Notifications',
                                        style: AppTypography.bodySmall.semiBold
                                            .copyWith(
                                              color: const Color(0xFF3F51B5),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ...dateItems.map(
                          (item) => NotificationTile(
                            item: item,
                            onTap: () => _openTarget(item),
                            onLongPress: () => _showMarkAsReadOptions(item),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_none_rounded,
              size: 64,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No notifications yet',
            style: AppTypography.titleSmall.withColor(Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'We\'ll notify you when something important happens.',
            style: AppTypography.bodySmall.withColor(Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
