import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/utils/date_time_utils.dart';
import 'package:unity/features/notifications/domain/entities/notification_item.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/notification_navigation_service.dart';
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
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetch();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (maxScroll - currentScroll <= 200) {
      context.read<NotificationBloc>().add(const LoadMoreNotificationsEvent());
    }
  }

  void _fetch({bool isRefresh = false}) {
    context.read<NotificationBloc>().add(
      FetchNotificationsEvent(isRefresh: isRefresh),
    );
  }

  Future<void> _openTarget(NotificationItem item) async {
    // Mark as read immediately when opened
    if (item.isMessage) {
      final chatId =
          item.payload['chat_id']?.toString() ??
          (item.payload['data'] is Map
              ? item.payload['data']['chat_id']?.toString()
              : null);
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

    final combinedPayload = Map<String, dynamic>.from(item.payload);
    if (!combinedPayload.containsKey('type') ||
        combinedPayload['type'] == null ||
        combinedPayload['type'].toString().isEmpty) {
      combinedPayload['type'] = item.type;
    }
    if (!combinedPayload.containsKey('title') || combinedPayload['title'] == null) {
      combinedPayload['title'] = item.title;
    }
    if (!combinedPayload.containsKey('body') || combinedPayload['body'] == null) {
      combinedPayload['body'] = item.body;
    }

    NotificationNavigationService.instance.handleNotificationData(
      combinedPayload,
      isFromNotificationScreen: true,
    );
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

  PreferredSizeWidget _buildAppBar(BuildContext context, bool hasUnread) {
    return SharedAppBar(
      titleText: 'Notification',
      isTransparent: true,
      actions: [
        if (hasUnread)
          IconButton(
            icon: Icon(Icons.done_all_rounded, color: AppColor.primary),
            tooltip: 'Mark all as read',
            onPressed: () {
              context.read<NotificationBloc>().add(
                MarkAllNotificationsAsReadEvent(),
              );
            },
          ),
      ],
    );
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

    // Sort items within each date group: unread first, then read.
    // Within each status, sort chronologically descending (newest first).
    for (final key in grouped.keys) {
      grouped[key]!.sort((a, b) {
        if (a.isRead != b.isRead) {
          return a.isRead
              ? 1
              : -1; // Unread (false) comes first, read (true) comes last
        }
        final aTime = DateTimeUtils.parseToUtc(a.createdAt);
        final bTime = DateTimeUtils.parseToUtc(b.createdAt);
        return bTime.compareTo(aTime);
      });
    }

    return grouped;
  }

  String _formatHeaderDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return 'Recent';
    try {
      final dt = DateTimeUtils.parseToUtc(iso).toLocal();
      return DateFormat('dd-MMM-yyyy').format(dt);
    } catch (_) {
      return 'Recent';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColor.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: BlocBuilder<NotificationBloc, NotificationState>(
            builder: (context, state) {
              final hasUnread =
                  state is NotificationsLoaded &&
                  state.notifications.any((n) => !n.isRead);
              return _buildAppBar(context, hasUnread);
            },
          ),
        ),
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
              return ErrorStateView(onRetry: () => _fetch(isRefresh: true));
            }

            if (state is NotificationsLoaded) {
              final items = state.notifications;
              if (items.isEmpty) {
                return _buildEmptyState();
              }

              final grouped = _groupNotificationsByDate(items);
              final dates = grouped.keys.toList();
              final isFetchingMore = state.isFetchingMore;

              return RefreshIndicator(
                onRefresh: () async => _fetch(isRefresh: true),
                color: AppColor.primary,
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: dates.length + (isFetchingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == dates.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColor.primary,
                            ),
                          ),
                        ),
                      );
                    }

                    final date = dates[index];
                    final dateItems = grouped[date]!;
                    final unreadCount = dateItems
                        .where((n) => !n.isRead)
                        .length;
                    final isFirst = index == 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 20, bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    date,
                                    style: AppTypography.bodyLarge.bold
                                        .copyWith(
                                          color: AppColor.textPrimary,
                                          fontSize: 15,
                                        ),
                                  ),
                                  if (unreadCount > 0) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColor.primary.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '$unreadCount new',
                                        style: AppTypography.bodySmall.bold
                                            .copyWith(
                                              color: AppColor.primary,
                                              fontSize: 11,
                                            ),
                                      ),
                                    ),
                                  ],
                                ],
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
                                      Icon(
                                        Icons.done_all_rounded,
                                        size: 16,
                                        color: AppColor.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Clear All',
                                        style: AppTypography.bodySmall.bold
                                            .copyWith(color: AppColor.primary),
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

            return _buildEmptyState();
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                Icons.notifications_off_outlined,
                size: 56,
                color: AppColor.primary.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'All Caught Up!',
              style: AppTypography.bodyLarge.bold.copyWith(
                color: AppColor.textPrimary,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have no new notifications. We will let you know when there\'s something new!',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
