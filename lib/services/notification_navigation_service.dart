import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:unity/features/peers/presentation/screens/my_peers_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/auth_storage.dart';

import 'package:unity/main.dart' show rootNavigatorKey;

import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/notifications/presentation/screens/notification_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_join_requests_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';


/// Handles FCM notification taps by navigating to the appropriate screen.
///
/// Works for both:
/// - App opened from **terminated** state via `getInitialMessage()`
/// - App resumed from **background** via `onMessageOpenedApp`
class NotificationNavigationService {
  NotificationNavigationService._();

  static final NotificationNavigationService instance =
      NotificationNavigationService._();

  bool _isAppReadyForNavigation = false;
  Map<String, dynamic>? _pendingNotificationData;

  /// Sets whether the app is fully ready to handle navigation (e.g. MainLayoutScreen is mounted).
  /// If set to true and there's a pending notification, it will be navigated to immediately.
  void setAppReadyForNavigation(bool ready) {
    _isAppReadyForNavigation = ready;
    debugPrint('[FCM-Nav] App ready for navigation set to: $ready');
    if (ready && _pendingNotificationData != null) {
      debugPrint('[FCM-Nav] App is now ready. Processing pending notification: $_pendingNotificationData');
      final data = _pendingNotificationData!;
      _pendingNotificationData = null;
      
      final navigator = rootNavigatorKey.currentState;
      if (navigator != null) {
        _processDataWithNavigator(navigator, data);
      }
    }
  }

  /// Call this once from [PushNotificationService.init] after the widget tree
  /// is ready (i.e. after the navigator key is attached).
  /// 
  /// On iOS, this handles both cold-start (app launched with notification) 
  /// and background (app resumed with notification) scenarios.
  void setupInteractiveMessageHandlers() {
    // 1. App opened from terminated state by tapping a notification.
    // On iOS, this is critical - must check immediately on app launch.
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        debugPrint('[FCM-Nav] ✅ App launched from terminated via notification.');
        debugPrint('[FCM-Nav] Initial message data: ${message.data}');
        _handleMessage(message);
      } else {
        debugPrint('[FCM-Nav] No initial message found (app was not launched via notification)');
      }
    }).catchError((e) {
      debugPrint('[FCM-Nav] Error handling initial message: $e');
    });

    // 2. App resumed from background by tapping a notification.
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        debugPrint('[FCM-Nav] ✅ App resumed from background via notification.');
        debugPrint('[FCM-Nav] Message data: ${message.data}');
        _handleMessage(message);
      },
      onError: (e) {
        debugPrint('[FCM-Nav] Error in onMessageOpenedApp listener: $e');
      },
    );
  }

  /// Public method to handle navigation based on a data map.
  /// Useful for in-app notification taps.
  void handleNotificationData(Map<String, dynamic> data) {
    _processData(data);
  }

  /// Determines the notification type from the FCM data payload and navigates
  /// to the corresponding screen using the global [rootNavigatorKey].
  void _handleMessage(RemoteMessage message) {
    _processData(message.data);
  }

  void _processData(Map<String, dynamic> data) {
    debugPrint('[FCM-Nav] Processing notification data: $data');

    if (!_isAppReadyForNavigation) {
      debugPrint('[FCM-Nav] App not ready yet. Storing notification payload as pending.');
      _pendingNotificationData = data;
      return;
    }

    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) {
      debugPrint('[FCM-Nav] ⚠️ Navigator not available yet. Retrying in 500ms...');
      Future.delayed(const Duration(milliseconds: 500), () {
        final retryNavigator = rootNavigatorKey.currentState;
        if (retryNavigator != null) {
          _processDataWithNavigator(retryNavigator, data);
        } else {
          debugPrint('[FCM-Nav] ❌ Navigator still not available after retry.');
        }
      });
      return;
    }
    
    _processDataWithNavigator(navigator, data);
  }

  void _processDataWithNavigator(NavigatorState navigator, Map<String, dynamic> data) async {
    try {
      // Guard: Ensure user is logged in
      final token = await AuthStorage().getToken();
      final isLoggedIn = token != null && token.isNotEmpty && token.trim().isNotEmpty;
      if (!isLoggedIn) {
        debugPrint('[FCM-Nav] User is not logged in. Aborting notification navigation.');
        return;
      }

      // --- Determine notification type from data payload ---
      // The backend typically sends one or more of these keys:
      //   type, notification_type, activity_type, notifiable_type
      final type = (data['type'] ?? '').toString().toLowerCase();
      final notificationType = (data['notification_type'] ?? '')
          .toString()
          .toLowerCase();
      final activityType = (data['activity_type'] ?? '').toString().toLowerCase();
      final notifiableType = (data['notifiable_type'] ?? '')
          .toString()
          .toLowerCase();

      debugPrint('[FCM-Nav] Notification types - type: $type, notificationType: $notificationType, '
          'activityType: $activityType, notifiableType: $notifiableType');

      // Helper to check if any field contains a keyword.
      bool anyContains(String keyword) =>
          type.contains(keyword) ||
          notificationType.contains(keyword) ||
          activityType.contains(keyword) ||
          notifiableType.contains(keyword);

      // --- 1. Chat / Message ---
      if (anyContains('message') || anyContains('chat')) {
        _navigateToChat(navigator, data);
        return;
      }

      // --- 2. Connection ---
      if (anyContains('connection')) {
        if (notificationType.contains('accepted')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const MyPeersScreen()),
          );
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const MyPeersScreen()),
          );
        }
        return;
      }

      // --- 3. P2P Meeting / Meeting Request ---
      if (anyContains('meeting') || anyContains('p2p')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const MeetingScheduleScreen()),
        );
        return;
      }

      // --- 4. Circle ---
      if (anyContains('circle')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const CircleJoinRequestsScreen(initialTab: 1),
          ),
        );
        return;
      }

      // --- 5. Business Deal ---
      if (anyContains('business_deal')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const BusinessDealsScreen(initialTab: 1),
          ),
        );
        return;
      }

      // --- 6. Testimonial ---
      if (anyContains('testimonial')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialsScreen()),
        );
        return;
      }

      // --- 7. Referral ---
      if (anyContains('referral')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const ReferralsScreen()),
        );
        return;
      }

      // --- 8. Requirement ---
      if (anyContains('requirement')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const MyRequirementsScreen()),
        );
        return;
      }

      // --- 9. Visitor Registration ---
      if (anyContains('visitor') || anyContains('register_visitor')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const RegisterVisitorHistoryScreen()),
        );
        return;
      }

      // --- Fallback: open the general Notifications screen ---
      debugPrint(
        '[FCM-Nav] Unknown notification type. Opening Notifications screen. '
        'type=$type, notification_type=$notificationType, '
        'activity_type=$activityType',
      );
      navigator.push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
    } catch (e, st) {
      debugPrint('[FCM-Nav] Error in _processDataWithNavigator: $e\n$st');
    }
  }


  // -------------------------------------------------------------------
  // Chat navigation helper
  // -------------------------------------------------------------------
  Future<void> _navigateToChat(
    NavigatorState navigator,
    Map<String, dynamic> data,
  ) async {
    final chatId = data['chat_id']?.toString();
    final senderId =
        data['sender_id']?.toString() ?? data['user_id']?.toString();

    if (chatId == null && senderId == null) {
      debugPrint(
        '[FCM-Nav] No chat_id or sender_id found, opening Notifications.',
      );
      navigator.push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
      return;
    }

    try {
      final chatService = ChatService();
      Chat? chat;

      // Try to find the chat by id first.
      if (chatId != null && chatId.isNotEmpty) {
        final chats = await chatService.getChats(perPage: 100);
        for (final c in chats) {
          if (c.id == chatId) {
            chat = c;
            break;
          }
        }
      }

      // Fallback: create or get chat with the sender.
      if (chat == null && senderId != null && senderId.isNotEmpty) {
        chat = await chatService.createOrGetChatWithUser(senderId);
      }

      if (chat != null) {
        navigator.push(
          MaterialPageRoute(builder: (_) => ChatScreen(chat: chat!)),
        );
      } else {
        debugPrint('[FCM-Nav] Could not resolve chat, opening Notifications.');
        navigator.push(
          MaterialPageRoute(builder: (_) => const NotificationScreen()),
        );
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error navigating to chat: $e');
      navigator.push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
    }
  }
}
