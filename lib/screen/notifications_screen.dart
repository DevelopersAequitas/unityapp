import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/meeting_schedule_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/circle_join_requests_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/testimonials_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/utils/dialog_utils.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _apiService.get(
        '/notifications',
        requiresAuth: true,
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final decoded = jsonDecode(response.body);
      dynamic data = decoded;
      if (decoded is Map<String, dynamic>) {
        data = decoded['data'] ?? decoded;
      }

      List<Map<String, dynamic>> items = const [];
      if (data is Map<String, dynamic> && data['items'] is List) {
        items = (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
      } else if (data is List) {
        items = data.whereType<Map<String, dynamic>>().toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        items = (data['data'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
      }

      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markAsRead(Map<String, dynamic> item) async {
    try {
      final notificationId = item['id']?.toString();
      if (notificationId == null) return;

      await _apiService.put(
        '/notifications/$notificationId/mark-as-read',
        body: {},
        requiresAuth: true,
      );

      // Refresh the notifications list
      await _load();
    } catch (e) {
      // Silently handle error
      print('Error marking as read: $e');
    }
  }

  String _when(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('dd,MMM,yyyy').format(dt);
    } catch (_) {
      return iso;
    }
  }

  Map<String, dynamic> _payloadData(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final data = payload['data'];
      if (data is Map<String, dynamic>) return data;
    }
    return const <String, dynamic>{};
  }

  String _titleFor(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final t = payload['title']?.toString().trim();
      if (t != null && t.isNotEmpty) return t;
      final data = _payloadData(item);
      final dt = data['title']?.toString().trim();
      if (dt != null && dt.isNotEmpty) return dt;
    }
    final type = item['type']?.toString().trim() ?? '';
    if (type.isEmpty) return 'Notification';
    if (type.toLowerCase() == 'new_message') return 'New Message';

    // Specific mappings for known types
    if (type == 'p2p_meeting_accepted') return 'Meeting Accepted';
    if (type == 'p2p_meeting_rejected') return 'Meeting Rejected';
    if (type == 'p2p_meeting_request') return 'Meeting Request';

    // Fallback: Format snake_case to Title Case
    return type
        .split('_')
        .map(
          (word) =>
              word.isEmpty
                  ? ''
                  : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }


  String _bodyFor(Map<String, dynamic> item) {
    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final b = payload['body']?.toString().trim();
      if (b != null && b.isNotEmpty) return b;
      final data = _payloadData(item);
      final db = data['body']?.toString().trim();
      if (db != null && db.isNotEmpty) return db;
    }
    final type = item['type']?.toString().trim() ?? '';
    if (type == 'p2p_meeting_accepted') {
      return 'Your meeting request has been accepted.';
    }
    if (type == 'p2p_meeting_rejected') {
      return 'Your meeting request has been rejected.';
    }
    if (type == 'p2p_meeting_request') {
      return 'You have a new meeting request.';
    }
    return '';
  }


  String _messageBodyFor(Map<String, dynamic> item) {
    final type = item['type']?.toString().trim();
    if (type?.toLowerCase() != 'new_message') return _bodyFor(item);

    final payload = item['payload'];
    if (payload is Map<String, dynamic>) {
      final sender = payload['sender'];
      final senderName = (sender is Map<String, dynamic>)
          ? sender['display_name']?.toString().trim() ?? 'Someone'
          : 'Someone';
      final messageText = payload['preview']?.toString().trim() ?? '';

      if (messageText.isNotEmpty) {
        return 'From: $senderName\n$messageText';
      }
      return 'From: $senderName';
    }
    return '';
  }

  Future<void> _openTarget(Map<String, dynamic> item) async {
    final itemType = item['type']?.toString().trim() ?? '';

    // Handle message notifications
    if (itemType.toLowerCase() == 'new_message') {
      final payload = item['payload'];
      if (payload is! Map<String, dynamic>) return;

      final sender = payload['sender'];
      if (sender is! Map<String, dynamic>) return;

      final chatId = payload['chat_id']?.toString();
      final senderId = sender['id']?.toString();
      final senderName = sender['display_name']?.toString() ?? 'User';
      final senderAvatar = sender['profile_photo_url']?.toString();

      if (chatId == null || senderId == null) return;

      final otherUser = ChatUser(
        id: senderId,
        displayName: senderName,
        profilePhotoUrl: senderAvatar,
      );

      final now = DateTime.now();
      final chat = Chat(
        id: chatId,
        user1Id: senderId,
        user2Id: 'current_user',
        createdAt: now,
        updatedAt: now,
        lastMessageAt: now,
        otherUser: otherUser,
        unreadCount: 1,
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
      );
      return;
    }

    final data = _payloadData(item);
    final activityType = data['activity_type']?.toString().trim() ?? '';
    final payload = item['payload'];
    final notificationType = (payload is Map<String, dynamic>)
        ? payload['notification_type']?.toString().trim() ?? ''
        : '';
    final notifiableType = (payload is Map<String, dynamic>)
        ? payload['notifiable_type']?.toString().trim() ?? ''
        : '';

    Widget? target;

    // Circle join request notifications (payload-driven)
    final nt = notificationType.toLowerCase();
    final it = itemType.toLowerCase();
    final ntt = notifiableType.toLowerCase();

    // Check for P2P meeting request notifications
    if ((nt.contains('p2p') && nt.contains('meeting')) ||
        (it.contains('p2p') && it.contains('meeting')) ||
        (ntt.contains('p2p') && ntt.contains('meeting')) ||
        nt.contains('meeting_request') ||
        it.contains('meeting_request')) {
      target = const MeetingScheduleScreen();
    }

    if (target == null &&
        ((nt.contains('circle') && nt.contains('join')) ||
            (it.contains('circle') && it.contains('join')) ||
            nt.contains('circle') ||
            it.contains('circle') ||
            ntt.contains('circle'))) {
      target = const CircleJoinRequestsScreen(initialTab: 1);
    }

    if (target == null) {
      switch (activityType) {
        case 'business_deal':
          target = const BusinessDealsScreen(initialTab: 1);
          break;
        case 'testimonial':
          target = const TestimonialsScreen();
          break;
        case 'referral':
          target = const ReferralsScreen();
          break;
        case 'requirement':
          target = const RequirementsScreen();
          break;
        case 'p2p_meeting':
          target = const MeetingScheduleScreen();
          break;
        case 'visitor_registration':
          target = const RegisterVisitorHistoryScreen();
          break;
      }
    }

    if (target == null) return;
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => target!));
  }

  Future<void> _clearAllNotifications() async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColor.warningLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColor.warning,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Clear All Notifications',
                  style: AppTypography.h3.copyWith(color: AppColor.textHeading),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to clear all notifications?',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(
                            color: AppColor.borderMedium,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(dialogContext);
                          await _clearNotifications();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.warning,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Clear',
                          style: AppTypography.button.withColor(Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _clearNotifications() async {
    try {
      final response = await _apiService.delete(
        '/notifications/clear',
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        if (mounted) {
          setState(() => _items = []);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notifications cleared')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  Widget _notificationTile(Map<String, dynamic> item) {
    final title = _titleFor(item);
    final type = item['type']?.toString().trim();
    final body = type?.toLowerCase() == 'new_message'
        ? _messageBodyFor(item)
        : _bodyFor(item);
    final createdAt = item['created_at']?.toString();
    final when = _when(createdAt);

    // Check if this is a meeting notification
    final payload = item['payload'];
    final notificationType = (payload is Map<String, dynamic>)
        ? payload['notification_type']?.toString().trim() ?? ''
        : '';
    final isMeetingNotification =
        (notificationType.contains('p2p') &&
            notificationType.contains('meeting')) ||
        notificationType.contains('meeting_request') ||
        type?.toLowerCase().contains('meeting_request') == true ||
        type?.toLowerCase().contains('p2p') == true;

    return GestureDetector(
      onLongPress: () {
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
                    _markAsRead(item);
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
      },
      child: InkWell(
        onTap: () => _openTarget(item),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: AppTypography.titleSmall.withColor(
                              AppColor.textHeading,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          when,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.textSecondary,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        body,
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Show badge for meeting notifications
              if (isMeetingNotification)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Meeting',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        title: Text(
          'Notifications',
          style: AppTypography.title.withColor(AppColor.textHeading),
        ),
        // centerTitle: true,
        // actions: _items.isNotEmpty
        //     ? [
        //         IconButton(
        //           icon: const Icon(Icons.delete_sweep_rounded),
        //           tooltip: 'Clear all notifications',
        //           onPressed: _clearAllNotifications,
        //         ),
        //       ]
        //     : null,
      ),
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Could not load notifications',
                        style: AppTypography.titleSmall.withColor(
                          AppColor.textHeading,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 700;
                  final maxW = isWide ? 640.0 : constraints.maxWidth;
                  final horizontal = isWide ? 24.0 : 16.0;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxW),
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            12,
                            horizontal,
                            16,
                          ),
                          children: [
                            if (_items.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColor.cardBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.inbox_outlined,
                                      size: 52,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'No notifications yet',
                                      style: AppTypography.titleSmall.withColor(
                                        AppColor.textHeading,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ..._items.map(_notificationTile),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
