import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/circles/presentation/screens/circle_members_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/features/peers/presentation/screens/my_peers_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/maintenance_service.dart';
import 'package:unity/main.dart' show rootNavigatorKey;

import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/notifications/presentation/screens/notification_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';

// Mapped screens imports
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated_circle;
import 'package:unity/features/circle_details/presentation/screens/circle_join_requests_screen.dart';
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/features/peers/presentation/screens/event_pass_screen.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/screen/deal_form_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';
import 'package:unity/features/impact/presentation/screens/add_impact_screen.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_views_history_screen.dart';

import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/screen/industry_insights_screen.dart';
import 'package:unity/screen/newsletter_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/features/circles/presentation/screens/circle_categories_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/features/requirements/presentation/screens/requirement_detail_screen.dart';
import 'package:unity/features/impact/presentation/screens/active_impact_cycle_screen.dart';
import 'package:unity/features/brand_partners/presentation/screens/brand_partner_details_screen.dart';
import 'package:unity/features/post_detail/presentation/screens/post_detail_screen.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/screen/circle_group_chat_screen.dart';
import 'package:unity/features/highlights/presentation/screens/entrepreneur_certification_history_screen.dart';
import 'package:unity/features/highlights/presentation/screens/leadership_certification_history_screen.dart';
import 'package:unity/features/profile/presentation/screens/global_peer_certificate_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/features/introduced_peers/presentation/screens/introduced_peers_screen.dart';
import 'package:unity/features/profile/presentation/screens/followers_list_screen.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/features/profile/data/models/profile_model.dart';
import 'package:unity/constants/notification_catalog.dart';
import 'package:unity/services/app_update_manager.dart';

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
      debugPrint(
        '[FCM-Nav] App is now ready. Processing pending notification: $_pendingNotificationData',
      );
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
    // On iOS & Android, this is critical for cold start notification routing.
    FirebaseMessaging.instance
        .getInitialMessage()
        .then((message) {
          if (message != null) {
            _handleMessage(message);
          } else {
            debugPrint(
              '[FCM-Nav] No initial message found (app was not launched via notification)',
            );
          }
        })
        .catchError((e) {
          debugPrint('[FCM-Nav] Error handling initial message: $e');
        });

    // 2. App resumed from background by tapping a notification.
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        _handleMessage(message);
      },
      onError: (e) {
        debugPrint('[FCM-Nav] Error in onMessageOpenedApp listener: $e');
      },
    );
  }

  static void _logGreen(String message) {
    debugPrint('\x1B[32m[FCM-Nav-TAP] 🔔 $message\x1B[0m');
  }

  static String? _extractPeerOrUserId(
    Map<String, dynamic> data, {
    String? currentUserId,
  }) {
    if (data['from_user'] is Map) {
      final id = data['from_user']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['to_user'] is Map) {
      final id = data['to_user']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['user'] is Map) {
      final id = data['user']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['follower'] is Map) {
      final id = data['follower']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['member'] is Map) {
      final id = data['member']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['viewer'] is Map) {
      final id = data['viewer']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null' && id != currentUserId) {
        return id;
      }
    }
    if (data['data'] is Map) {
      final nested = Map<String, dynamic>.from(data['data'] as Map);
      final id = _extractPeerOrUserId(nested, currentUserId: currentUserId);
      if (id != null && id.isNotEmpty && id != 'null') return id;
    }
    if (data['payload'] is Map) {
      final nested = Map<String, dynamic>.from(data['payload'] as Map);
      final id = _extractPeerOrUserId(nested, currentUserId: currentUserId);
      if (id != null && id.isNotEmpty && id != 'null') return id;
    }
    final candidateKeys = [
      'from_user_id',
      'to_user_id',
      'viewer_id',
      'accepter_id',
      'target_user_id',
      'recipient_id',
      'accepted_by',
      'user_id',
      'member_id',
      'follower_id',
      'sender_id',
      'actor_id',
      'peer_id',
      'author_id',
      'requester_id',
      'connection_user_id',
    ];
    for (final k in candidateKeys) {
      final val = data[k]?.toString();
      if (val != null &&
          val.isNotEmpty &&
          val != 'null' &&
          val != currentUserId) {
        return val;
      }
    }
    return null;
  }

  static Future<String?> _resolvePeerIdAsync(
    Map<String, dynamic> data, {
    String? currentUserId,
  }) async {
    final directId = _extractPeerOrUserId(data, currentUserId: currentUserId);
    if (directId != null && directId.isNotEmpty && directId != currentUserId) {
      return directId;
    }

    final bodyText = (data['body'] ?? data['message'] ?? '').toString();
    final titleText = (data['title'] ?? '').toString();

    final match =
        RegExp(
          r'([A-Za-z0-9\s]+?)\s+from\s+',
          caseSensitive: false,
        ).firstMatch(bodyText) ??
        RegExp(
          r'([A-Za-z0-9\s]+?)\s+could be',
          caseSensitive: false,
        ).firstMatch(bodyText) ??
        RegExp(
          r'New Post from\s+([A-Za-z0-9\s]+?)(?:$|\n|\r)',
          caseSensitive: false,
        ).firstMatch(titleText);

    if (match != null) {
      final peerName = match.group(1)?.trim();
      if (peerName != null && peerName.isNotEmpty) {
        try {
          final results = await ConnectionService().searchMembers(peerName);
          for (final r in results) {
            if (r.id.isNotEmpty && r.id != currentUserId) {
              return r.id;
            }
          }
        } catch (e) {
          debugPrint('[FCM-Nav] Error resolving peer name $peerName: $e');
        }
      }
    }
    return null;
  }

  static String? _extractPostId(Map<String, dynamic> data) {
    if (data['post'] is Map) {
      final id = data['post']['id']?.toString();
      if (id != null && id.isNotEmpty && id != 'null') return id;
    }
    if (data['data'] is Map) {
      final nested = Map<String, dynamic>.from(data['data'] as Map);
      final id = _extractPostId(nested);
      if (id != null && id.isNotEmpty && id != 'null') return id;
    }
    if (data['payload'] is Map) {
      final nested = Map<String, dynamic>.from(data['payload'] as Map);
      final id = _extractPostId(nested);
      if (id != null && id.isNotEmpty && id != 'null') return id;
    }
    final candidateKeys = [
      'post_id',
      'target_post_id',
      'item_id',
      'model_id',
      'entity_id',
    ];
    for (final k in candidateKeys) {
      final val = data[k]?.toString();
      if (val != null && val.isNotEmpty && val != 'null') return val;
    }
    if (data['reference_type']?.toString().toLowerCase() == 'post') {
      final refId = data['reference_id']?.toString();
      if (refId != null && refId.isNotEmpty && refId != 'null') return refId;
    }
    return null;
  }

  static Future<bool> _navigateToPostDetail(
    NavigatorState navigator,
    String postId, {
    String? fallbackMemberId,
    bool allowProfileFallback = false,
  }) async {
    showDialog(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final result = await PostService().fetchPostById(postId);
      if (navigator.mounted) {
        Navigator.pop(navigator.context); // close loader
      }
      if (result['success'] == true && result['post'] != null) {
        final post = result['post'] as PostModel;
        _logGreen('✅ Navigating to PostDetailScreen for postId: $postId');
        navigator.push(
          MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
        );
        return true;
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error fetching post $postId: $e');
      if (navigator.mounted) {
        Navigator.pop(navigator.context); // close loader
      }
    }

    if (allowProfileFallback &&
        fallbackMemberId != null &&
        fallbackMemberId.isNotEmpty) {
      _logGreen(
        '✅ Post fetch failed/unavailable, navigating to MemberProfileScreen for memberId: $fallbackMemberId',
      );
      navigator.push(
        MaterialPageRoute(
          builder: (_) => MemberProfileScreen(memberId: fallbackMemberId),
        ),
      );
      return true;
    }
    return false;
  }

  static Future<void> _navigateToFollowersScreen(NavigatorState navigator) async {
    final authStorage = AuthStorage();
    final currentUserId = await authStorage.getUserId() ?? '';
    final cached = ProfileRemoteDataSourceImpl().getCachedProfile();
    final currentUserName = cached?.fullName ?? 'Followers';

    _logGreen('✅ Navigating to FollowersListScreen for current user: $currentUserId');
    navigator.push(
      MaterialPageRoute(
        builder: (_) => FollowersListScreen(
          userId: currentUserId,
          userName: currentUserName,
        ),
      ),
    );
  }

  static void _navigateToIntroducedPeersScreen(
    NavigatorState navigator, {
    int initialIndex = 1,
  }) {
    _logGreen(
      '✅ Navigating to IntroducedPeersScreen (index: $initialIndex, ${initialIndex == 1 ? "My Invites" : "Top Community Builders"})',
    );
    navigator.push(
      MaterialPageRoute(
        builder: (_) => IntroducedPeersScreen(initialIndex: initialIndex),
      ),
    );
  }

  /// Public method to handle navigation based on a data map.
  /// Useful for in-app notification taps.
  void handleNotificationData(
    Map<String, dynamic> data, {
    bool isFromNotificationScreen = false,
  }) {
    _logGreen(
      'IN-APP NOTIFICATION TAPPED => Data: $data (fromNotificationScreen: $isFromNotificationScreen)',
    );
    _processData(data, isFromNotificationScreen: isFromNotificationScreen);
  }

  /// Determines the notification type from the FCM data payload and navigates
  /// to the corresponding screen using the global [rootNavigatorKey].
  void _handleMessage(RemoteMessage message) {
    _logGreen(
      'SYSTEM TRAY NOTIFICATION TAPPED => MessageID: ${message.messageId}, Data: ${message.data}',
    );
    _processData(message.data);
  }

  void _processData(
    Map<String, dynamic> data, {
    bool isFromNotificationScreen = false,
  }) {
    if (MaintenanceService.instance.maintenanceNotifier.value.isActive ||
        MaintenanceService.enableMockActive) {
      debugPrint(
        '[FCM-Nav] Maintenance is currently active. Suppressing notification navigation.',
      );
      return;
    }

    // Build a unified payload map combining top-level keys AND nested 'data' keys
    final Map<String, dynamic> mergedPayload = Map<String, dynamic>.from(data);
    if (data['data'] is Map) {
      final nestedData = Map<String, dynamic>.from(data['data'] as Map);
      nestedData.forEach((key, val) {
        if (!mergedPayload.containsKey(key) ||
            mergedPayload[key] == null ||
            mergedPayload[key].toString().isEmpty) {
          mergedPayload[key] = val;
        }
      });
    }
    final payload = mergedPayload;

    if (!_isAppReadyForNavigation) {
      _logGreen('App not ready yet. Storing notification payload as pending.');
      _pendingNotificationData = payload;
      return;
    }

    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) {
      _logGreen('⚠️ Navigator not available yet. Retrying in 500ms...');
      Future.delayed(const Duration(milliseconds: 500), () {
        final retryNavigator = rootNavigatorKey.currentState;
        if (retryNavigator != null) {
          _processDataWithNavigator(
            retryNavigator,
            payload,
            isFromNotificationScreen: isFromNotificationScreen,
          );
        } else {
          debugPrint('[FCM-Nav] ❌ Navigator still not available after retry.');
        }
      });
      return;
    }

    _processDataWithNavigator(
      navigator,
      payload,
      isFromNotificationScreen: isFromNotificationScreen,
    );
  }

  void _processDataWithNavigator(
    NavigatorState navigator,
    Map<String, dynamic> payload, {
    bool isFromNotificationScreen = false,
  }) async {
    try {
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] ========================================\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] 🔔 Title: ${payload['title']}\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] 🏷️  Category: ${payload['category']}\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] 📌 Type: ${payload['type'] ?? payload['notification_type'] ?? payload['activity_type']}\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] 📱 Screen: ${payload['screen'] ?? payload['navigation_screen']}\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] 📦 Payload JSON: ${jsonEncode(payload)}\x1B[0m');
      debugPrint('\x1B[32m[NOTIFICATION-DATA-DUMP] ========================================\x1B[0m');
      _logGreen('NAVIGATING FOR NOTIFICATION TAP => Payload: $payload');
      // Guard: Ensure user is logged in
      final token = await AuthStorage().getToken();
      final isLoggedIn =
          token != null && token.isNotEmpty && token.trim().isNotEmpty;
      if (!isLoggedIn) {
        debugPrint(
          '[FCM-Nav] User is not logged in. Aborting notification navigation.',
        );
        return;
      }

      final typeStr =
          (payload['type'] ??
                  payload['notification_type'] ??
                  payload['activity_type'] ??
                  '')
              .toString()
              .toLowerCase();
      final categoryStr = (payload['category'] ?? '').toString().toLowerCase();

      final isRequirementNotification =
          typeStr.contains('requirement') ||
          categoryStr.contains('requirement') ||
          payload.containsKey('requirement_id') ||
          (payload['notifiable_type']?.toString().toLowerCase().contains('requirement') ?? false);

      if (isRequirementNotification) {
        final reqId =
            payload['requirement_id']?.toString() ??
            payload['entity_id']?.toString() ??
            payload['target_id']?.toString() ??
            payload['item_id']?.toString() ??
            payload['model_id']?.toString() ??
            payload['id']?.toString();

        _logGreen('✅ Identified Requirement Notification, navigating for reqId: $reqId');
        if (reqId != null && reqId.isNotEmpty) {
          if (!navigator.mounted) return;
          if (AccessControlService.isFreePeer) {
            showSubscriptionBottomSheet(navigator.context);
            return;
          }
          navigator.push(
            MaterialPageRoute(
              builder: (_) => RequirementDetailScreen(requirementId: reqId),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const MyRequirementsScreen()),
          );
        }
        return;
      }

      final isPostNotification =
          typeStr.contains('post') ||
          categoryStr.contains('post') ||
          payload['reference_type']?.toString().toLowerCase() == 'post' ||
          typeStr.contains('like') ||
          categoryStr.contains('like') ||
          typeStr.contains('comment') ||
          categoryStr.contains('comment');

      final extractedPostId = _extractPostId(payload);
      if (extractedPostId != null &&
          extractedPostId.isNotEmpty &&
          isPostNotification) {
        _logGreen(
          'Identified Post Notification with postId: $extractedPostId, routing to PostDetailScreen',
        );
        final authorId = _extractPeerOrUserId(payload);
        final success = await _navigateToPostDetail(
          navigator,
          extractedPostId,
          fallbackMemberId: authorId,
        );
        if (success) {
          _logGreen(
            '✅ Successfully navigated to Post Detail Screen for postId: $extractedPostId',
          );
          return;
        }
      }

      final isMemberIntroduced =
          typeStr.contains('member_introduced') ||
          categoryStr.contains('member_introduced') ||
          typeStr.contains('introduced_peer') ||
          categoryStr.contains('introduced_peer') ||
          (payload['data'] is Map &&
              ((payload['data']['type']?.toString().toLowerCase() == 'member_introduced') ||
               (payload['data']['category']?.toString().toLowerCase() == 'member_introduced') ||
               (payload['data']['activity_type']?.toString().toLowerCase() == 'member_introduced')));

      if (isMemberIntroduced) {
        _logGreen(
          'Identified member_introduced notification, routing to IntroducedPeersScreen (My Invites tab)',
        );
        _navigateToIntroducedPeersScreen(navigator, initialIndex: 1);
        return;
      }

      final isFollowNotification =
          typeStr.contains('follow_requested') ||
          categoryStr.contains('follow_requested') ||
          typeStr.contains('new_follower') ||
          categoryStr.contains('new_follower') ||
          categoryStr == 'follower' ||
          typeStr == 'follower' ||
          (payload['data'] is Map &&
              ((payload['data']['category']?.toString().toLowerCase() == 'follow_requested') ||
               (payload['data']['type']?.toString().toLowerCase() == 'follow_requested') ||
               (payload['data']['category']?.toString().toLowerCase() == 'new_follower') ||
               (payload['data']['type']?.toString().toLowerCase() == 'new_follower')));

      if (isFollowNotification) {
        _logGreen(
          'Identified follow notification, routing to FollowersListScreen for current user',
        );
        await _navigateToFollowersScreen(navigator);
        return;
      }

      final rawScreen =
          (payload['navigation_screen'] ??
                  payload['screen'] ??
                  payload['tap_destination'] ??
                  payload['route'] ??
                  payload['target'] ??
                  payload['screen_name'] ??
                  payload['action_url'] ??
                  payload['page'] ??
                  payload['destination'] ??
                  '')
              .toString()
              .trim();
      if (rawScreen.isNotEmpty) {
        final cleanScreen = rawScreen.startsWith('/')
            ? rawScreen
            : '/$rawScreen';
        _logGreen('Found navigation_screen path: $cleanScreen');

        if (await _handleNavigationScreenRoute(
          navigator,
          cleanScreen,
          payload,
        )) {
          _logGreen('✅ Successfully navigated to screen: $cleanScreen');
          return;
        }
      }

      final catalogMatch = NotificationCatalog.findMatch(payload);
      if (catalogMatch != null && catalogMatch.defaultScreen != null) {
        final defScreen = catalogMatch.defaultScreen!.startsWith('/')
            ? catalogMatch.defaultScreen!
            : '/${catalogMatch.defaultScreen!}';
        _logGreen(
          'Found catalog match #${catalogMatch.id} defaultScreen: $defScreen',
        );
        if (await _handleNavigationScreenRoute(navigator, defScreen, payload)) {
          _logGreen('✅ Successfully navigated via catalog match: $defScreen');
          return;
        }
      }

      final directUrl =
          (payload['url'] ??
                  payload['web_url'] ??
                  payload['link'] ??
                  payload['redirect_url'] ??
                  payload['action_url'] ??
                  '')
              .toString()
              .trim();
      if (directUrl.isNotEmpty &&
          (directUrl.startsWith('http://') ||
              directUrl.startsWith('https://'))) {
        final uri = Uri.tryParse(directUrl);
        if (uri != null) {
          debugPrint('[FCM-Nav] Launching external link URL: $directUrl');
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      }

      final feature = (payload['feature'] ?? '').toString().toLowerCase();
      if (feature.isNotEmpty) {
        if (feature.contains('activities summary')) {
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(0);
          return;
        }
        if (feature.contains('leaderboard')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
          );
          return;
        }
        if (feature.contains('ads')) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const BusinessDealsScreen(initialTab: 1),
            ),
          );
          return;
        }
        if (feature.contains('peers') || feature.contains('peer')) {
          final currentUserId = await AuthStorage().getUserId();
          final peerId = await _resolvePeerIdAsync(
            payload,
            currentUserId: currentUserId,
          );

          if (peerId != null && peerId.isNotEmpty && peerId != currentUserId) {
            final validPeerId = peerId;
            _logGreen(
              '✅ Navigating to MemberProfileScreen for peer: $validPeerId',
            );
            navigator.push(
              MaterialPageRoute(
                builder: (_) => MemberProfileScreen(memberId: validPeerId),
              ),
            );
          } else {
            _logGreen('✅ Navigating to Matches / Peer Discovery screen');
            navigator.push(
              MaterialPageRoute(builder: (_) => const MatchesScreen()),
            );
          }
          return;
        }
        if (feature.contains('events management')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const EventsScreen()),
          );
          return;
        }
        if (feature.contains('industries')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const IndustryInsightsScreen()),
          );
          return;
        }
        if (feature.contains('circles') || feature.contains('circle')) {
          final circleId = payload['circle_id']?.toString();
          if (circleId != null &&
              circleId.isNotEmpty &&
              circleId != payload['notification_id']?.toString()) {
            _logGreen(
              '✅ Navigating to CircleMembersScreen for circleId: $circleId',
            );
            navigator.push(
              MaterialPageRoute(
                builder: (_) => CircleMembersScreen(
                  circleId: circleId,
                  isJoined: false,
                  title: payload['title']?.toString(),
                ),
              ),
            );
          } else {
            _logGreen('✅ Navigating to Explore / Trending Circles tab');
            navigator.popUntil((r) => r.isFirst);
            AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
          }
          return;
        }
        if (feature.contains('collaboration')) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const CollaborationsHubScreen(initialTabIndex: 0),
            ),
          );
          return;
        }
        if (feature.contains('referral')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const ReferralsScreen()),
          );
          return;
        }
        if (feature.contains('circle categories')) {
          _fetchAndNavigateList<CircleCategoryModel>(
            navigator,
            endpoint: ApiEndpoints.circleCategories,
            parser: (json) => CircleCategoryModel.fromJson(json),
            builder: (list) => CircleCategoriesScreen(categories: list),
          );
          return;
        }
        if (feature.contains('impact cycles')) {
          _fetchAndNavigate<ActiveImpactCycleModel>(
            navigator,
            endpoint: ApiEndpoints.activeImpactCycle,
            parser: (json) => ActiveImpactCycleModel.fromJson(json),
            builder: (cycle) => ActiveImpactCycleScreen(cycle: cycle),
          );
          return;
        }
        if (feature.contains('business deals')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const DealFormScreen()),
          );
          return;
        }
        if (feature.contains('testimonials')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const TestimonialFormScreen()),
          );
          return;
        }
        if (feature.contains('coins') ||
            feature.contains('coin') ||
            feature.contains('wallet')) {
          _logGreen('✅ Navigating to ClaimYourCoinScreen');
          navigator.push(
            MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
          );
          return;
        }
        if (feature.contains('recommend a peer') ||
            feature.contains('recommend')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const RecommendPeerFormScreen()),
          );
          return;
        }
        if (feature.contains('become a leader') ||
            feature.contains('rising leader')) {
          final leaderId =
              payload['leader_id']?.toString() ??
              payload['member_id']?.toString();
          if (leaderId != null && leaderId.isNotEmpty) {
            navigator.push(
              MaterialPageRoute(
                builder: (_) => MemberProfileScreen(memberId: leaderId),
              ),
            );
          } else {
            navigator.push(
              MaterialPageRoute(
                builder: (_) => const LeadershipInterestFormScreen(),
              ),
            );
          }
          return;
        }
        if (feature.contains('life impact')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const AddImpactScreen()),
          );
          return;
        }
        if (feature.contains('leadership')) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const LeadershipInterestFormScreen(),
            ),
          );
          return;
        }
        if (feature.contains('notifications & email')) {
          if (AppConfigService.instance.isFeatureEnabled('newsletter')) {
            navigator.push(
              MaterialPageRoute(builder: (_) => const NewsletterScreen()),
            );
            return;
          }
        }
        if (feature.contains('event gallery')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const EventGalleryScreen()),
          );
          return;
        }
        if (feature.contains('wallet & finance')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
          );
          return;
        }
        if (feature.contains('streak')) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
          );
          return;
        }
        if (feature.contains('app-wide')) {
          final activity = (payload['activity'] ?? '').toString().toLowerCase();
          if (activity.contains('streak')) {
            navigator.push(
              MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
            );
          } else {
            navigator.popUntil((r) => r.isFirst);
            AppNavigationService.instance.switchTab(0);
          }
          return;
        }
      }

      final type = (payload['type'] ?? '').toString().toLowerCase();
      final notificationType = (payload['notification_type'] ?? '')
          .toString()
          .toLowerCase();
      final activityType = (payload['activity_type'] ?? '')
          .toString()
          .toLowerCase();
      final notifiableType = (payload['notifiable_type'] ?? '')
          .toString()
          .toLowerCase();
      final action = (payload['action'] ?? '').toString().toLowerCase();
      final entityType = (payload['entity_type'] ?? '')
          .toString()
          .toLowerCase();
      final category = (payload['category'] ?? '').toString().toLowerCase();
      final mailable = (payload['mailable'] ?? '').toString().toLowerCase();

      debugPrint(
        '[FCM-Nav] Keyword matching - type: $type, notificationType: $notificationType, '
        'activityType: $activityType, notifiableType: $notifiableType, action: $action, entityType: $entityType, mailable: $mailable',
      );

      bool anyContains(String keyword) =>
          type.contains(keyword) ||
          notificationType.contains(keyword) ||
          activityType.contains(keyword) ||
          notifiableType.contains(keyword) ||
          action.contains(keyword) ||
          entityType.contains(keyword) ||
          category.contains(keyword) ||
          mailable.contains(keyword);

      if (anyContains('message') || anyContains('chat')) {
        _navigateToChat(navigator, payload);
        return;
      }

      if (anyContains('follow') ||
          type.contains('follow') ||
          category.contains('follow') ||
          action.contains('follow')) {
        _logGreen(
          '✅ Navigating to FollowersListScreen for follow notification',
        );
        await _navigateToFollowersScreen(navigator);
        return;
      }

      if (anyContains('incoming') ||
          (anyContains('connection') && anyContains('request')) ||
          (anyContains('peer') && anyContains('request')) ||
          type.contains('connection_request') ||
          type.contains('incoming_request')) {
        debugPrint(
          '[FCM-Nav] Fast direct navigation to Incoming Requests screen',
        );
        if (!navigator.mounted) return;
        PeersBloc? peersBloc;
        try {
          peersBloc = navigator.context.read<PeersBloc>();
        } catch (_) {}

        if (peersBloc != null) {
          if (peersBloc.state is PeersInitial) {
            peersBloc.add(const LoadPeersData(forceRefresh: false));
          }

          final initialItems = (peersBloc.state is PeersLoaded)
              ? (peersBloc.state as PeersLoaded).incomingRequests
              : const [];

          navigator.push(
            MaterialPageRoute(
              builder: (ctx) => BlocProvider.value(
                value: peersBloc!,
                child: PeersListScreen(
                  title: 'Incoming Requests',
                  items: initialItems,
                ),
              ),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const MyPeersScreen(openRequests: true),
            ),
          );
        }
        return;
      }

      if (anyContains('connection_accepted') ||
          anyContains('accepted') ||
          type.contains('connection_accepted') ||
          category.contains('connection_accepted')) {
        final currentUserId = await AuthStorage().getUserId();
        final targetUserId = _extractPeerOrUserId(
          payload,
          currentUserId: currentUserId,
        );
        if (targetUserId != null && targetUserId.isNotEmpty) {
          _logGreen(
            '✅ Navigating to MemberProfileScreen for connection accepted: $targetUserId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: targetUserId),
            ),
          );
          return;
        }
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const MyPeersScreen(openConnections: true),
          ),
        );
        return;
      }

      if (anyContains('connection') ||
          anyContains('peer') ||
          anyContains('recommend')) {
        final openRequests = anyContains('request');
        navigator.push(
          MaterialPageRoute(
            builder: (_) => MyPeersScreen(openRequests: openRequests),
          ),
        );
        return;
      }

      if (anyContains('circle') || anyContains('trending')) {
        final circleId =
            payload['circle_id']?.toString() ?? payload['id']?.toString();
        if (circleId != null &&
            circleId.isNotEmpty &&
            circleId != payload['notification_id']?.toString()) {
          _logGreen(
            '✅ Navigating to CircleMembersScreen for circleId: $circleId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => CircleMembersScreen(
                circleId: circleId,
                isJoined: false,
                title: payload['title']?.toString(),
              ),
            ),
          );
        } else {
          _logGreen('✅ Navigating to Explore / Trending Circles tab');
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
        }
        return;
      }

      if (anyContains('business_deal') || anyContains('deal')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const BusinessDealsScreen(initialTab: 1),
          ),
        );
        return;
      }

      if (anyContains('testimonial')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialsScreen()),
        );
        return;
      }

      if (anyContains('referral')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const ReferralsScreen()),
        );
        return;
      }

      if (anyContains('meeting') ||
          anyContains('p2p') ||
          anyContains('1to1') ||
          anyContains('one_to_one')) {
        _logGreen('✅ Navigating to MeetingScheduleScreen for meeting/p2p');
        navigator.push(
          MaterialPageRoute(builder: (_) => const MeetingScheduleScreen()),
        );
        return;
      }

      if (anyContains('circle_join') ||
          (anyContains('circle') && anyContains('request'))) {
        _logGreen('✅ Navigating to CircleJoinRequestsScreen for circle join request');
        navigator.push(
          MaterialPageRoute(builder: (_) => const CircleJoinRequestsScreen()),
        );
        return;
      }

      if (anyContains('coin') ||
          anyContains('wallet') ||
          anyContains('reward')) {
        _logGreen('✅ Navigating to ClaimYourCoinScreen');
        navigator.push(
          MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
        );
        return;
      }

      if (anyContains('impact') || anyContains('story')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const LifeImpactHistoryScreen()),
        );
        return;
      }

      if (anyContains('update') || anyContains('version')) {
        if (navigator.mounted) {
          AppUpdateManager.checkAndProcessUpdates(navigator.context);
        }
        return;
      }

      if (anyContains('requirement')) {
        final reqId =
            payload['requirement_id']?.toString() ??
            payload['entity_id']?.toString() ??
            payload['target_id']?.toString() ??
            payload['item_id']?.toString() ??
            payload['model_id']?.toString() ??
            payload['id']?.toString();

        if (reqId != null && reqId.isNotEmpty) {
          if (!navigator.mounted) return;
          if (AccessControlService.isFreePeer) {
            showSubscriptionBottomSheet(navigator.context);
            return;
          }
          navigator.push(
            MaterialPageRoute(
              builder: (_) => RequirementDetailScreen(requirementId: reqId),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const MyRequirementsScreen()),
          );
        }
        return;
      }

      if (anyContains('event') || anyContains('qr')) {
        final eventId = (payload['event_id'] ?? payload['id'] ?? '').toString();
        if (eventId.isNotEmpty) {
          final event = EventModel(
            occurrenceId: eventId,
            eventId: eventId,
            title: payload['title']?.toString() ?? 'Event Pass',
            eventType: 'event',
            startAt: DateTime.now(),
            endAt: DateTime.now(),
            displayDate: '',
            displayTime: '',
            isPaid: false,
            ticketPrice: '0.00',
            registeredCount: 1,
            qrCheckinEnabled: true,
            canRegister: false,
            visitorRegistrationEnabled: false,
            memberRegistrationEnabled: true,
            userRegistration: UserRegistrationInfo(
              isRegistered: true,
              registrationId: eventId,
              status: 'approved',
              paymentStatus: 'paid',
            ),
          );
          navigator.push(
            MaterialPageRoute(builder: (_) => EventPassScreen(event: event)),
          );
          return;
        }
        navigator.push(MaterialPageRoute(builder: (_) => const EventsScreen()));
        return;
      }

      if (anyContains('brand') ||
          anyContains('offer') ||
          anyContains('partner')) {
        final partnerId =
            payload['partner_id']?.toString() ??
            payload['brand_partner_id']?.toString() ??
            payload['id']?.toString();
        if (partnerId != null && partnerId.isNotEmpty) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => BrandPartnerDetailsScreen(partnerId: partnerId),
            ),
          );
        } else {
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(0);
        }
        return;
      }

      if (anyContains('membership') ||
          anyContains('expire') ||
          anyContains('expiry') ||
          anyContains('welcome')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const ProfileScreen(isOwnProfile: true),
          ),
        );
        return;
      }

      if (anyContains('certif') ||
          anyContains('entrepreneur_certification') ||
          anyContains('leadership_certification') ||
          anyContains('peer_certificate') ||
          anyContains('global_peer')) {
        final certType =
            (payload['certification_type'] ??
                    payload['type'] ??
                    payload['notification_type'] ??
                    payload['category'] ??
                    '')
                .toString()
                .toLowerCase();

        final titleStr = (payload['title'] ?? '').toString().toLowerCase();
        final bodyStr = (payload['body'] ?? payload['message'] ?? '')
            .toString()
            .toLowerCase();

        if (certType.contains('global_peer') ||
            certType.contains('peer_cert') ||
            titleStr.contains('global peer certificate')) {
          await _navigateToGlobalPeerCertificate(navigator);
          return;
        }

        if (certType.contains('leadership') ||
            titleStr.contains('leadership') ||
            bodyStr.contains('leadership')) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const LeadershipCertificationHistoryScreen(),
            ),
          );
          return;
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const EntrepreneurCertificationHistoryScreen(),
            ),
          );
          return;
        }
      }

      if (anyContains('post') ||
          anyContains('like') ||
          anyContains('comment')) {
        final postId = _extractPostId(payload);
        final memberId = _extractPeerOrUserId(payload);

        if (postId != null && postId.isNotEmpty) {
          final success = await _navigateToPostDetail(
            navigator,
            postId,
            fallbackMemberId: memberId,
          );
          if (success) return;
        }

        if (memberId != null && memberId.isNotEmpty) {
          _logGreen(
            '✅ Navigating to MemberProfileScreen for memberId: $memberId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: memberId),
            ),
          );
          return;
        }

        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return;
      }

      debugPrint(
        '[FCM-Nav] Unmapped notification type. type=$type, notification_type=$notificationType, activity_type=$activityType',
      );

      if (isFromNotificationScreen) {
        if (navigator.mounted) {
          ScaffoldMessenger.of(navigator.context).showSnackBar(
            const SnackBar(
              content: Text('Could not open details for this notification'),
            ),
          );
        }
      } else {
        navigator.push(
          MaterialPageRoute(
            settings: const RouteSettings(name: 'NotificationScreen'),
            builder: (_) => const NotificationScreen(),
          ),
        );
      }
    } catch (e, st) {
      debugPrint('[FCM-Nav] Error in _processDataWithNavigator: $e\n$st');
    }
  }

  Future<bool> _handleNavigationScreenRoute(
    NavigatorState navigator,
    String route,
    Map<String, dynamic> data,
  ) async {
    switch (route.toLowerCase()) {
      case '/home':
      case '/feed':
      case '/app-wide':
      case '/app_wide':
        final feature = (data['feature'] ?? '').toString().toLowerCase();
        final activity = (data['activity'] ?? '').toString().toLowerCase();
        final title = (data['title'] ?? '').toString().toLowerCase();
        final category = (data['category'] ?? '').toString().toLowerCase();

        if (feature.contains('leaderboard') ||
            activity.contains('leaderboard') ||
            title.contains('leaderboard') ||
            category.contains('leaderboard') ||
            feature.contains('streak') ||
            activity.contains('streak') ||
            title.contains('streak')) {
          _logGreen('✅ Navigating to LeaderboardScreen');
          navigator.push(
            MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
          );
          return true;
        }

        if (feature.contains('circle') ||
            activity.contains('circle') ||
            category.contains('circle') ||
            title.contains('circle') ||
            data['circle_id'] != null) {
          final circleId =
              data['circle_id']?.toString() ?? data['id']?.toString();
          if (circleId != null &&
              circleId.isNotEmpty &&
              circleId != data['notification_id']?.toString()) {
            _logGreen(
              '✅ Navigating to CircleMembersScreen for circleId: $circleId',
            );
            navigator.push(
              MaterialPageRoute(
                builder: (_) => CircleMembersScreen(
                  circleId: circleId,
                  isJoined: false,
                  title: data['title']?.toString(),
                ),
              ),
            );
            return true;
          } else {
            _logGreen('✅ Navigating to Explore / Trending Circles tab');
            navigator.popUntil((r) => r.isFirst);
            AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
            return true;
          }
        }

        if (feature.contains('peer') ||
            activity.contains('peer') ||
            title.contains('connection') ||
            title.contains('meet your next big connection') ||
            title.contains('peer')) {
          final currentUserId = await AuthStorage().getUserId();
          final targetPeerId = await _resolvePeerIdAsync(
            data,
            currentUserId: currentUserId,
          );

          if (targetPeerId != null &&
              targetPeerId.isNotEmpty &&
              targetPeerId != currentUserId) {
            final validTargetPeerId = targetPeerId;
            _logGreen(
              '✅ Navigating to MemberProfileScreen for peer: $validTargetPeerId',
            );
            navigator.push(
              MaterialPageRoute(
                builder: (_) =>
                    MemberProfileScreen(memberId: validTargetPeerId),
              ),
            );
            return true;
          } else {
            _logGreen('✅ Navigating to Matches / Peer Discovery screen');
            navigator.push(
              MaterialPageRoute(builder: (_) => const MatchesScreen()),
            );
            return true;
          }
        }

        if (feature.contains('ad') ||
            feature.contains('deal') ||
            activity.contains('deal')) {
          _logGreen('✅ Navigating to BusinessDealsScreen');
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const BusinessDealsScreen(initialTab: 1),
            ),
          );
          return true;
        }

        if (feature.contains('event') || activity.contains('event')) {
          _logGreen('✅ Navigating to EventsScreen');
          navigator.push(
            MaterialPageRoute(builder: (_) => const EventsScreen()),
          );
          return true;
        }

        if (feature.contains('coin') ||
            feature.contains('wallet') ||
            activity.contains('coin') ||
            activity.contains('wallet') ||
            title.contains('coin') ||
            category.contains('coin')) {
          _logGreen('✅ Navigating to ClaimYourCoinScreen');
          navigator.push(
            MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
          );
          return true;
        }

        if (feature.contains('impact') || activity.contains('impact')) {
          _logGreen('✅ Navigating to LifeImpactHistoryScreen');
          navigator.push(
            MaterialPageRoute(builder: (_) => const LifeImpactHistoryScreen()),
          );
          return true;
        }

        if (feature.contains('summary') || activity.contains('summary')) {
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(0);
          return true;
        }

        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return true;

      case '/circle_members':
      case '/circle-members':
      case '/circle_member':
      case '/circle-member':
        final circleId =
            data['circle_id']?.toString() ?? data['id']?.toString();
        if (circleId != null &&
            circleId.isNotEmpty &&
            circleId != data['notification_id']?.toString()) {
          _logGreen(
            '✅ Navigating to CircleMembersScreen for circleId: $circleId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => CircleMembersScreen(
                circleId: circleId,
                isJoined: false,
                title: data['title']?.toString(),
              ),
            ),
          );
          return true;
        } else {
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
          return true;
        }

      case '/dashboard':
      case '/daily-summary':
      case '/daily_summary':
      case '/activities-summary':
      case '/activities_summary':
        final cat = (data['category'] ?? data['notification_type'] ?? data['activity_type'] ?? '').toString().toLowerCase();
        final type = (data['type'] ?? '').toString().toLowerCase();
        final notifiableType = (data['notifiable_type'] ?? '').toString().toLowerCase();
        final combined = '$cat $type $notifiableType ${(data['title'] ?? '')}'.toLowerCase();

        if (combined.contains('connection_accepted') || (combined.contains('connection') && combined.contains('accept'))) {
          final currentUserId = await AuthStorage().getUserId();
          final targetUserId = _extractPeerOrUserId(data, currentUserId: currentUserId);
          if (targetUserId != null && targetUserId.isNotEmpty) {
            _logGreen('✅ Navigating to MemberProfileScreen for connection accepted: $targetUserId');
            navigator.push(
              MaterialPageRoute(builder: (_) => MemberProfileScreen(memberId: targetUserId)),
            );
            return true;
          }
          navigator.push(MaterialPageRoute(builder: (_) => const MyPeersScreen(openConnections: true)));
          return true;
        }

        if (combined.contains('connection_request') || (combined.contains('connection') && combined.contains('request'))) {
          navigator.push(MaterialPageRoute(builder: (_) => const MyPeersScreen(openRequests: true)));
          return true;
        }

        if (combined.contains('circle_join') || (combined.contains('circle') && combined.contains('request'))) {
          _logGreen('✅ Navigating to CircleJoinRequestsScreen for circle join request');
          navigator.push(MaterialPageRoute(builder: (_) => const CircleJoinRequestsScreen()));
          return true;
        }

        if (combined.contains('profile_view') || combined.contains('viewed your profile')) {
          final viewerId = _extractPeerOrUserId(data);
          if (viewerId != null && viewerId.isNotEmpty) {
            _logGreen('✅ Navigating to MemberProfileScreen for profile viewer: $viewerId');
            navigator.push(
              MaterialPageRoute(builder: (_) => MemberProfileScreen(memberId: viewerId)),
            );
            return true;
          }
          navigator.push(MaterialPageRoute(builder: (_) => const ProfileViewsHistoryScreen()));
          return true;
        }

        if (combined.contains('member_introduced') || combined.contains('introduced_peer')) {
          _logGreen('✅ Navigating to IntroducedPeersScreen (My Invites tab) for member_introduced in summary');
          _navigateToIntroducedPeersScreen(navigator, initialIndex: 1);
          return true;
        }

        if (combined.contains('follow_requested') || combined.contains('new_follower') || combined.contains('follower') || combined.contains('following')) {
          _logGreen('✅ Navigating to FollowersListScreen for follower in summary');
          await _navigateToFollowersScreen(navigator);
          return true;
        }

        if (combined.contains('referral')) {
          _logGreen('✅ Navigating to ReferralsScreen for activity_referral');
          navigator.push(MaterialPageRoute(builder: (_) => const ReferralsScreen()));
          return true;
        }

        if (combined.contains('deal') || combined.contains('business_deal')) {
          _logGreen('✅ Navigating to BusinessDealsScreen for activity_deal');
          navigator.push(MaterialPageRoute(builder: (_) => const BusinessDealsScreen(initialTab: 1)));
          return true;
        }

        if (combined.contains('testimonial')) {
          _logGreen('✅ Navigating to TestimonialsScreen for activity_testimonial');
          navigator.push(MaterialPageRoute(builder: (_) => const TestimonialsScreen()));
          return true;
        }

        if (combined.contains('meeting') || combined.contains('p2p') || combined.contains('1to1') || combined.contains('one_to_one')) {
          _logGreen('✅ Navigating to MeetingScheduleScreen for activity_meeting');
          navigator.push(MaterialPageRoute(builder: (_) => const MeetingScheduleScreen()));
          return true;
        }

        if (combined.contains('life_impact') || combined.contains('impact_received') || combined.contains('impact')) {
          _logGreen('✅ Navigating to LifeImpactHistoryScreen for impact notification');
          navigator.push(MaterialPageRoute(builder: (_) => const LifeImpactHistoryScreen()));
          return true;
        }

        if (combined.contains('requirement')) {
          final reqId = data['requirement_id']?.toString() ?? data['id']?.toString();
          if (reqId != null && reqId.isNotEmpty) {
            navigator.push(MaterialPageRoute(builder: (_) => RequirementDetailScreen(requirementId: reqId)));
            return true;
          }
          navigator.push(MaterialPageRoute(builder: (_) => const MyRequirementsScreen()));
          return true;
        }

        final postId = _extractPostId(data);
        if (postId != null && postId.isNotEmpty) {
          final authorId = _extractPeerOrUserId(data);
          final success = await _navigateToPostDetail(navigator, postId, fallbackMemberId: authorId);
          if (success) return true;
        }

        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return true;

      case '/peer-discovery':
      case '/peer_discovery':
      case '/matches':
      case '/find-peers':
        navigator.push(
          MaterialPageRoute(builder: (_) => const MatchesScreen()),
        );
        return true;

      case '/incoming-requests':
      case '/incoming_requests':
      case '/connection-requests':
      case '/connection_requests':
      case '/requests':
      case '/peer-requests':
      case '/peer_requests':
        PeersBloc? peersBloc;
        try {
          peersBloc = navigator.context.read<PeersBloc>();
        } catch (_) {}

        if (peersBloc != null) {
          if (peersBloc.state is PeersInitial) {
            peersBloc.add(const LoadPeersData(forceRefresh: false));
          }

          final initialItems = (peersBloc.state is PeersLoaded)
              ? (peersBloc.state as PeersLoaded).incomingRequests
              : const [];

          navigator.push(
            MaterialPageRoute(
              builder: (ctx) => BlocProvider.value(
                value: peersBloc!,
                child: PeersListScreen(
                  title: 'Incoming Requests',
                  items: initialItems,
                ),
              ),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const MyPeersScreen(openRequests: true),
            ),
          );
        }
        return true;

      case '/my-connections':
      case '/my_connections':
      case '/connections':
      case '/connection-accepted':
      case '/connection_accepted':
      case '/connection_approved':
      case '/connection-approved':
        final currentUserId = await AuthStorage().getUserId();
        final targetUserId = _extractPeerOrUserId(
          data,
          currentUserId: currentUserId,
        );
        if (targetUserId != null && targetUserId.isNotEmpty) {
          _logGreen(
            '✅ Navigating to MemberProfileScreen for connection accepted: $targetUserId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: targetUserId),
            ),
          );
          return true;
        }
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const MyPeersScreen(openConnections: true),
          ),
        );
        return true;

      case '/follow_requested':
      case '/follow-requested':
      case '/follower_requests':
      case '/follower-requests':
      case '/new_follower':
      case '/new-follower':
      case '/follower':
      case '/followers':
      case '/following':
      case '/my-following':
      case '/my_following':
        final postId = _extractPostId(data);
        if (postId != null && postId.isNotEmpty) {
          final authorId = _extractPeerOrUserId(data);
          final success = await _navigateToPostDetail(
            navigator,
            postId,
            fallbackMemberId: authorId,
          );
          if (success) return true;
        }

        _logGreen(
          '✅ Navigating to FollowersListScreen for follower route: $route',
        );
        await _navigateToFollowersScreen(navigator);
        return true;

      case '/introduced_peers':
      case '/introduced-peers':
      case '/top_community_builders':
      case '/top-community-builders':
      case '/my_invites':
      case '/my-invites':
      case '/member_introduced':
      case '/member-introduced':
        final isTopBuilders = route.contains('top_community_builders') ||
            route.contains('top-community-builders');
        _navigateToIntroducedPeersScreen(
          navigator,
          initialIndex: isTopBuilders ? 0 : 1,
        );
        return true;

      case '/user-profile':
      case '/user_profile':
      case '/member-profile':
      case '/member_profile':
        final userPostId = _extractPostId(data);
        if (userPostId != null && userPostId.isNotEmpty) {
          final authorId = _extractPeerOrUserId(data);
          final success = await _navigateToPostDetail(
            navigator,
            userPostId,
            fallbackMemberId: authorId,
          );
          if (success) return true;
        }

        final targetUserId = _extractPeerOrUserId(data);
        if (targetUserId != null && targetUserId.isNotEmpty) {
          _logGreen(
            '✅ Navigating to MemberProfileScreen for memberId: $targetUserId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: targetUserId),
            ),
          );
          return true;
        }
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const MyPeersScreen(openConnections: true),
          ),
        );
        return true;

      case '/circle_join_request_submitted':
      case '/circle-join-request-submitted':
      case '/circle_join_requests':
      case '/circle-join-requests':
      case '/circle_join_request':
      case '/circle-join-request':
      case '/circle_requests':
      case '/circle-requests':
      case '/circle_request':
      case '/circle-request':
        _logGreen('✅ Navigating to CircleJoinRequestsScreen');
        navigator.push(
          MaterialPageRoute(builder: (_) => const CircleJoinRequestsScreen()),
        );
        return true;

      case '/trending-circle':
      case '/trending_circle':
      case '/join-circle':
      case '/join_circle':
      case '/circle-join':
      case '/circle_join':
      case '/explore-circles':
      case '/explore_circles':
      case '/circles':
        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
        return true;

      case '/circle-details':
      case '/circle_details':
      case '/circle-detail':
      case '/circle_detail':
        final circleId =
            data['circle_id']?.toString() ?? data['id']?.toString();
        if (circleId != null && circleId.isNotEmpty) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => BlocProvider(
                create: (context) => CircleDetailsBloc(
                  getCircleDetailsUseCase: GetCircleDetailsUseCase(
                    CircleDetailsRepositoryImpl(
                      CircleDetailsRemoteDataSourceImpl(ApiService()),
                    ),
                  ),
                  getCircleMembersUseCase: GetCircleMembersUseCase(
                    CircleDetailsRepositoryImpl(
                      CircleDetailsRemoteDataSourceImpl(ApiService()),
                    ),
                  ),
                  checkJoinRequestUseCase: CheckJoinRequestUseCase(
                    CircleDetailsRepositoryImpl(
                      CircleDetailsRemoteDataSourceImpl(ApiService()),
                    ),
                  ),
                ),
                child: migrated_circle.CircleDetailsScreen(circleId: circleId),
              ),
            ),
          );
        } else {
          debugPrint(
            '[FCM-Nav] Missing circle_id/id for /circle-details, switching to Circles tab.',
          );
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(3);
        }
        return true;

      case '/leaderboard':
      case '/streak':
      case '/streaks':
      case '/streak-keeper':
      case '/streak_keeper':
      case '/app-wide-streak':
      case '/app_wide_streak':
        navigator.push(
          MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
        );
        return true;

      case '/wallet':
      case '/coins':
      case '/rewards':
      case '/coin-claim':
      case '/coin_claim':
      case '/claim-coins':
      case '/claim_coins':
      case '/claim-your-coin':
      case '/claim_your_coin':
      case '/claim-your-coins':
      case '/claim_your_coins':
        _logGreen('✅ Navigating to ClaimYourCoinScreen');
        navigator.push(
          MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
        );
        return true;

      case '/activity_referral':
      case '/activity-referral':
      case '/activity_referrals':
      case '/activity-referrals':
      case '/referral':
      case '/referrals':
      case '/referral_report':
      case '/referral-report':
        navigator.push(
          MaterialPageRoute(builder: (_) => const ReferralsScreen()),
        );
        return true;

      case '/events':
      case '/event':
      case '/events_list':
      case '/events-list':
        navigator.push(MaterialPageRoute(builder: (_) => const EventsScreen()));
        return true;

      case '/event_pass':
      case '/event-pass':
      case '/event_qr':
      case '/event-qr':
      case '/events/pass':
      case '/events/qr':
        final eventId = (data['event_id'] ?? data['id'] ?? '').toString();
        final occurrenceId = (data['occurrence_id'] ?? '').toString();
        final registrationId = (data['registration_id'] ?? '').toString();
        final event = EventModel(
          occurrenceId: occurrenceId.isNotEmpty ? occurrenceId : eventId,
          eventId: eventId,
          title: data['title']?.toString() ?? 'Event Pass',
          eventType: 'event',
          startAt: DateTime.now(),
          endAt: DateTime.now(),
          displayDate: '',
          displayTime: '',
          isPaid: false,
          ticketPrice: '0.00',
          registeredCount: 1,
          qrCheckinEnabled: true,
          canRegister: false,
          visitorRegistrationEnabled: false,
          memberRegistrationEnabled: true,
          userRegistration: (registrationId.isNotEmpty || eventId.isNotEmpty)
              ? UserRegistrationInfo(
                  isRegistered: true,
                  registrationId: registrationId.isNotEmpty
                      ? registrationId
                      : eventId,
                  status: 'approved',
                  paymentStatus: 'paid',
                )
              : null,
        );
        navigator.push(
          MaterialPageRoute(builder: (_) => EventPassScreen(event: event)),
        );
        return true;

      case '/add-deal':
      case '/add_deal':
      case '/log-deal':
      case '/log_deal':
        navigator.push(
          MaterialPageRoute(builder: (_) => const DealFormScreen()),
        );
        return true;

      case '/activity_testimonial':
      case '/activity-testimonial':
      case '/activity_testimonials':
      case '/activity-testimonials':
      case '/testimonials':
      case '/testimonial':
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialsScreen()),
        );
        return true;

      case '/give-testimonial':
      case '/give_testimonial':
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialFormScreen()),
        );
        return true;

      case '/add_story':
      case '/add-story':
      case '/add_impact':
      case '/add-impact':
        navigator.push(
          MaterialPageRoute(builder: (_) => const AddImpactScreen()),
        );
        return true;

      case '/life-impact':
      case '/life_impact':
      case '/impact':
      case '/impacts':
      case '/impact_submitted':
      case '/impact-submitted':
      case '/impact_approved':
      case '/impact-approved':
      case '/life-impact/history':
      case '/life_impact/history':
      case '/life-impact-history':
      case '/life_impact_history':
      case '/impact-history':
      case '/impact_history':
      case '/impact_detail':
      case '/impact-detail':
        final isHistory =
            route.contains('history') ||
            route.contains('detail') ||
            route.contains('submit') ||
            route.contains('approved') ||
            (data['type'] ?? data['notification_type'] ?? '')
                .toString()
                .contains('submit') ||
            data['impact_id'] != null;
        if (isHistory) {
          navigator.push(
            MaterialPageRoute(builder: (_) => const LifeImpactHistoryScreen()),
          );
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const AddImpactScreen()),
          );
        }
        return true;

      case '/collaboration':
      case '/collaborations':
      case '/find-and-build-collaboration':
      case '/find_and_build_collaboration':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const CollaborationsHubScreen(initialTabIndex: 0),
          ),
        );
        return true;

      case '/industry-insights':
      case '/industry_insights':
      case '/insights':
      case '/industry-insight':
      case '/industries':
        navigator.push(
          MaterialPageRoute(builder: (_) => const IndustryInsightsScreen()),
        );
        return true;

      case '/store':
      case '/rewards-store':
      case '/rewards_store':
      case '/wallet-finance':
      case '/wallet_finance':
        navigator.push(
          MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
        );
        return true;

      case '/event-gallery':
      case '/event_gallery':
      case '/gallery':
        navigator.push(
          MaterialPageRoute(builder: (_) => const EventGalleryScreen()),
        );
        return true;

      case '/leadership-application':
      case '/leadership_application':
      case '/apply_leadership':
      case '/apply-leadership':
      case '/leadership':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const LeadershipInterestFormScreen(),
          ),
        );
        return true;

      case '/newsletter':
      case '/digest':
      case '/weekly_digest':
      case '/weekly-digest':
      case '/community_digest':
      case '/weekly-community-digest':
        if (!AppConfigService.instance.isFeatureEnabled('newsletter')) {
          debugPrint(
            '[NotificationNavigationService] Newsletter feature is disabled. Ignoring navigation.',
          );
          return false;
        }
        navigator.push(
          MaterialPageRoute(builder: (_) => const NewsletterScreen()),
        );
        return true;

      case '/membership':
      case '/memberships':
      case '/membership_dashboard':
      case '/membership-dashboard':
      case '/renew_membership':
      case '/renew-membership':
      case '/membership_welcome':
      case '/membership-welcome':
      case '/membership_status_changed':
      case '/membership-status-changed':
      case '/membership_expiry':
      case '/membership-expiry':
      case '/membership_expired':
      case '/membership-expired':
      case '/membership_status_email_sent':
      case '/membership-status-email-sent':
      case '/membership-update':
      case '/membership_update':
      case '/membership_upgraded':
      case '/membership-upgraded':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const ProfileScreen(isOwnProfile: true),
          ),
        );
        return true;

      case '/peer_profile':
      case '/peer-profile':
      case '/leader-profile':
      case '/leader_profile':
      case '/leader_spotlight':
      case '/leader-spotlight':
      case '/become_a_leader':
      case '/become-a-leader':
      case '/profile':
        final typeLower = (data['type'] ?? '').toString().toLowerCase();
        final catLower = (data['category'] ?? '').toString().toLowerCase();
        final actLower = (data['activity_type'] ?? '').toString().toLowerCase();
        if (typeLower.contains('member_introduced') ||
            catLower.contains('member_introduced') ||
            actLower.contains('member_introduced') ||
            typeLower.contains('introduced_peer') ||
            catLower.contains('introduced_peer')) {
          _logGreen(
            '✅ Navigating to IntroducedPeersScreen (My Invites tab) for member_introduced in profile route',
          );
          _navigateToIntroducedPeersScreen(navigator, initialIndex: 1);
          return true;
        }

        if (typeLower.contains('follow') ||
            catLower.contains('follow') ||
            actLower.contains('follow')) {
          _logGreen(
            '✅ Navigating to FollowersListScreen for follower in profile route',
          );
          await _navigateToFollowersScreen(navigator);
          return true;
        }

        final leaderId =
            data['reference_id']?.toString() ??
            data['leader_id']?.toString() ??
            data['member_id']?.toString() ??
            data['user_id']?.toString() ??
            data['author_id']?.toString() ??
            data['id']?.toString();
        final scrollToPostId =
            data['post_id']?.toString() ?? data['scrollToPostId']?.toString();
        if (leaderId != null && leaderId.isNotEmpty) {
          final authStorage = AuthStorage();
          final currentUserId = await authStorage.getUserId();
          if (currentUserId != null && leaderId == currentUserId) {
            navigator.push(
              MaterialPageRoute(
                builder: (_) => const ProfileScreen(isOwnProfile: true),
              ),
            );
          } else {
            navigator.push(
              MaterialPageRoute(
                builder: (_) => MemberProfileScreen(
                  memberId: leaderId,
                  scrollToPostId: scrollToPostId,
                ),
              ),
            );
          }
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const ProfileScreen(isOwnProfile: true),
            ),
          );
        }
        return true;

      case '/profile_viewed':
      case '/profile-viewed':
      case '/profile_views':
      case '/profile-views':
      case '/profile_analytics':
      case '/profile-analytics':
        final viewerId =
            data['viewer_id']?.toString() ??
            (data['viewer'] is Map ? data['viewer']['id']?.toString() : null) ??
            data['user_id']?.toString() ??
            data['member_id']?.toString();
        if (viewerId != null && viewerId.isNotEmpty) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: viewerId),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const ProfileViewsHistoryScreen(),
            ),
          );
        }
        return true;

      case '/brand-partner':
      case '/brand_partner':
      case '/brand-partner-details':
      case '/brand_partner_details':
      case '/partner_detail':
      case '/partner-detail':
      case '/partner_details':
      case '/partner-details':
        final partnerId =
            data['partner_id']?.toString() ??
            data['brand_partner_id']?.toString() ??
            data['id']?.toString();
        if (partnerId != null && partnerId.isNotEmpty) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => BrandPartnerDetailsScreen(partnerId: partnerId),
            ),
          );
        } else {
          navigator.popUntil((r) => r.isFirst);
          AppNavigationService.instance.switchTab(0);
        }
        return true;

      case '/brand-partner-offer':
      case '/brand_partner_offer':
      case '/brand_offer':
      case '/brand-offer':
      case '/offer_detail':
      case '/offer-detail':
      case '/offer_details':
      case '/offer-details':
        final partnerId =
            data['partner_id']?.toString() ??
            data['brand_partner_id']?.toString();
        if (partnerId != null && partnerId.isNotEmpty) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => BrandPartnerDetailsScreen(partnerId: partnerId),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const BusinessDealsScreen(initialTab: 1),
            ),
          );
        }
        return true;

      case '/activity_p2p_meeting':
      case '/activity-p2p-meeting':
      case '/activity_meeting':
      case '/activity-meeting':
      case '/p2p_meetings':
      case '/p2p-meetings':
      case '/p2p_meeting_requests':
      case '/p2p-meeting-requests':
      case '/p2p_meeting_request':
      case '/p2p-meeting-request':
      case '/p2p':
      case '/meeting_detail':
      case '/meeting-detail':
      case '/meeting_schedule':
      case '/meeting-schedule':
      case '/meetings':
      case '/meeting':
      case '/p2p-meeting':
      case '/p2p_meeting':
        navigator.push(
          MaterialPageRoute(builder: (_) => const MeetingScheduleScreen()),
        );
        return true;

      case '/circle_chat':
      case '/circle-chat':
      case '/circle_group_chat':
      case '/circle-group-chat':
        _navigateToChat(navigator, data);
        return true;

      case '/direct_chat':
      case '/direct-chat':
      case '/chat':
      case '/chat-screen':
      case '/chat_screen':
      case '/message':
      case '/messages':
        _navigateToChat(navigator, data);
        return true;

      case '/app_store':
      case '/app-store':
      case '/app_update':
      case '/app-update':
        if (navigator.mounted) {
          AppUpdateManager.checkAndProcessUpdates(navigator.context);
        }
        return true;

      case '/notifications':
      case '/notification':
      case '/all-notifications':
      case '/all_notifications':
        navigator.push(
          MaterialPageRoute(builder: (_) => const NotificationScreen()),
        );
        return true;

      case '/support':
      case '/support_ticket':
      case '/support-ticket':
      case '/help':
        navigator.push(
          MaterialPageRoute(builder: (_) => const NotificationScreen()),
        );
        return true;

      case '/requirement-details':
      case '/requirement-detail':
      case '/requirements':
      case '/my-requirements':
      case '/requirement':
        final reqId =
            data['requirement_id']?.toString() ??
            data['entity_id']?.toString() ??
            data['target_id']?.toString() ??
            data['item_id']?.toString() ??
            data['id']?.toString();

        if (reqId != null && reqId.isNotEmpty) {
          if (AccessControlService.isFreePeer) {
            showSubscriptionBottomSheet(navigator.context);
            return true;
          }
          navigator.push(
            MaterialPageRoute(
              builder: (_) => RequirementDetailScreen(requirementId: reqId),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const MyRequirementsScreen()),
          );
        }
        return true;

      case '/create_post':
      case '/create-post':
      case '/createpost':
      case '/add_post':
      case '/add-post':
      case '/addpost':
        navigator.push(
          MaterialPageRoute(builder: (_) => const CreatePostScreen()),
        );
        return true;

      case '/new_post':
      case '/new-post':
      case '/post':
      case '/posts':
      case '/post-detail':
      case '/post_detail':
      case '/post-details':
      case '/post_details':
      case '/post_like':
      case '/post-like':
      case '/post_liked':
      case '/post-liked':
      case '/post_comment':
      case '/post-comment':
      case '/post_comments':
      case '/post-comments':
        if (data.containsKey('requirement_id') ||
            (data['category']?.toString().toLowerCase().contains('requirement') ?? false) ||
            (data['type']?.toString().toLowerCase().contains('requirement') ?? false) ||
            (data['activity_type']?.toString().toLowerCase().contains('requirement') ?? false) ||
            (data['notifiable_type']?.toString().toLowerCase().contains('requirement') ?? false)) {
          final reqId =
              data['requirement_id']?.toString() ??
              data['entity_id']?.toString() ??
              data['target_id']?.toString() ??
              data['item_id']?.toString() ??
              data['id']?.toString();
          if (reqId != null && reqId.isNotEmpty) {
            if (AccessControlService.isFreePeer) {
              showSubscriptionBottomSheet(navigator.context);
              return true;
            }
            navigator.push(
              MaterialPageRoute(
                builder: (_) => RequirementDetailScreen(requirementId: reqId),
              ),
            );
            return true;
          }
        }

        final postId = _extractPostId(data);
        final memberId = _extractPeerOrUserId(data);

        if (postId != null && postId.isNotEmpty) {
          final success = await _navigateToPostDetail(
            navigator,
            postId,
            fallbackMemberId: memberId,
          );
          if (success) return true;
        }

        if (memberId != null && memberId.isNotEmpty) {
          _logGreen(
            '✅ Navigating to MemberProfileScreen for memberId: $memberId',
          );
          navigator.push(
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: memberId),
            ),
          );
          return true;
        }

        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return true;

      case '/deals':
      case '/business-deals':
      case '/business_deals':
      case '/business-deal':
      case '/business_deal':
      case '/activity_business_deal':
      case '/activity-business-deal':
        final adUrl = data['ad_url']?.toString() ?? data['url']?.toString();
        if (adUrl != null && adUrl.isNotEmpty) {
          final uri = Uri.tryParse(adUrl);
          if (uri != null) {
            launchUrl(uri, mode: LaunchMode.externalApplication).catchError((
              e,
            ) {
              debugPrint('[FCM-Nav] Failed to launch external ad URL: $e');
              navigator.push(
                MaterialPageRoute(
                  builder: (_) => const BusinessDealsScreen(initialTab: 1),
                ),
              );
              return true;
            });
            return true;
          }
        }
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const BusinessDealsScreen(initialTab: 1),
          ),
        );
        return true;

      case '/categories':
      case '/circle-categories':
        _fetchAndNavigateList<CircleCategoryModel>(
          navigator,
          endpoint: ApiEndpoints.circleCategories,
          parser: (json) => CircleCategoryModel.fromJson(json),
          builder: (list) => CircleCategoriesScreen(categories: list),
        );
        return true;

      case '/impact-cycle':
      case '/life-impact/cycles/active':
        _fetchAndNavigate<ActiveImpactCycleModel>(
          navigator,
          endpoint: ApiEndpoints.activeImpactCycle,
          parser: (json) => ActiveImpactCycleModel.fromJson(json),
          builder: (cycle) => ActiveImpactCycleScreen(cycle: cycle),
        );
        return true;

      case '/recommendation':
        navigator.push(
          MaterialPageRoute(builder: (_) => const RecommendPeerFormScreen()),
        );
        return true;

      case '/entrepreneur-certification':
      case '/entrepreneur_certification':
      case '/entrepreneur-certification-history':
      case '/entrepreneur_certification_history':
      case '/entrepreneur-certification/history':
      case '/entrepreneur_certification/history':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const EntrepreneurCertificationHistoryScreen(),
          ),
        );
        return true;

      case '/leadership-certification':
      case '/leadership_certification':
      case '/leadership-certification-history':
      case '/leadership_certification_history':
      case '/leadership-certification/history':
      case '/leadership_certification/history':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const LeadershipCertificationHistoryScreen(),
          ),
        );
        return true;

      case '/certification':
      case '/certifications':
      case '/certificate':
      case '/certificates':
      case '/user-certifications':
      case '/user_certifications':
        final certType =
            (data['certification_type'] ??
                    data['type'] ??
                    data['category'] ??
                    '')
                .toString()
                .toLowerCase();
        final title = (data['title'] ?? '').toString().toLowerCase();
        final body = (data['body'] ?? data['message'] ?? '')
            .toString()
            .toLowerCase();
        if (certType.contains('leadership') ||
            title.contains('leadership') ||
            body.contains('leadership')) {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const LeadershipCertificationHistoryScreen(),
            ),
          );
        } else {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => const EntrepreneurCertificationHistoryScreen(),
            ),
          );
        }
        return true;

      case '/global-peer-certificate':
      case '/global_peer_certificate':
      case '/peer-certificate':
      case '/peer_certificate':
        _navigateToGlobalPeerCertificate(navigator);
        return true;

      default:
        return false;
    }
  }

  Future<void> _navigateToGlobalPeerCertificate(
    NavigatorState navigator,
  ) async {
    try {
      final profileService = ProfileService();
      final profileResult = await profileService.getProfile();
      if (profileResult['success'] == true && profileResult['data'] != null) {
        final profile = ProfileModel.fromJson(
          Map<String, dynamic>.from(profileResult['data'] as Map),
        );
        navigator.push(
          MaterialPageRoute(
            builder: (_) => GlobalPeerCertificateScreen(profile: profile),
          ),
        );
        return;
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error loading profile for certificate screen: $e');
    }
    navigator.push(
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(isOwnProfile: true),
      ),
    );
  }

  // -------------------------------------------------------------------
  // Chat navigation helper
  // -------------------------------------------------------------------
  Future<void> _navigateToChat(
    NavigatorState navigator,
    Map<String, dynamic> data,
  ) async {
    final circleId =
        data['circle_id']?.toString() ??
        (data['data'] is Map ? data['data']['circle_id']?.toString() : null);
    if (circleId != null && circleId.isNotEmpty) {
      final circleName =
          data['circle_name']?.toString() ??
          (data['data'] is Map
              ? data['data']['circle_name']?.toString()
              : null) ??
          'Circle';
      navigator.push(
        MaterialPageRoute(
          builder: (_) => CircleGroupChatScreen(
            circle: CircleModel(
              id: circleId,
              name: circleName,
              tagline: '',
              bannerColor: '',
              icon: '',
              memberCount: 0,
              activityFrequency: '',
              description: '',
              activities: const [],
              members: const [],
              leaders: const [],
            ),
          ),
        ),
      );
      return;
    }

    final chatId = data['chat_id']?.toString();
    final senderId =
        data['sender_id']?.toString() ?? data['user_id']?.toString();

    if (chatId == null && senderId == null) {
      debugPrint(
        '[FCM-Nav] No chat_id or sender_id found, opening Notifications.',
      );
      final currentRoute = ModalRoute.of(navigator.context);
      if (currentRoute?.settings.name != 'NotificationScreen') {
        navigator.push(
          MaterialPageRoute(
            settings: const RouteSettings(name: 'NotificationScreen'),
            builder: (_) => const NotificationScreen(),
          ),
        );
      }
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
        if (navigator.mounted) {
          final currentRoute = ModalRoute.of(navigator.context);
          if (currentRoute?.settings.name != 'NotificationScreen') {
            navigator.push(
              MaterialPageRoute(
                settings: const RouteSettings(name: 'NotificationScreen'),
                builder: (_) => const NotificationScreen(),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error navigating to chat: $e');
      if (navigator.mounted) {
        final currentRoute = ModalRoute.of(navigator.context);
        if (currentRoute?.settings.name != 'NotificationScreen') {
          navigator.push(
            MaterialPageRoute(
              settings: const RouteSettings(name: 'NotificationScreen'),
              builder: (_) => const NotificationScreen(),
            ),
          );
        }
      }
    }
  }

  Future<void> _fetchAndNavigate<T>(
    NavigatorState navigator, {
    required String endpoint,
    required T Function(Map<String, dynamic>) parser,
    required Widget Function(T) builder,
  }) async {
    showDialog(
      context: navigator.context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final response = await ApiService().get(endpoint, requiresAuth: true);
      debugPrint(
        '[FCM-Nav] API Response for $endpoint: Status=${response.statusCode}, Body=${response.body}',
      );
      try {
        navigator.pop();
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final dataJson = decoded['data'];
        if (dataJson is Map) {
          final data = parser(Map<String, dynamic>.from(dataJson));
          navigator.push(MaterialPageRoute(builder: (_) => builder(data)));
        } else {
          throw Exception('Invalid data format in response');
        }
      } else if (response.statusCode == 404) {
        debugPrint(
          '[FCM-Nav] 404 returned. Using mock fallback for $endpoint.',
        );
        Map<String, dynamic>? mockData;
        if (endpoint == ApiEndpoints.newsletter) {
          mockData = {
            "id": "nl_week_26",
            "published_date": "2026-06-22",
            "title": "This Week in Peers Global",
            "content_html":
                "<h1>Top Deals & Circle News</h1><p>Our network closed \$150k in deals this week. We have exciting updates on circles including new features and networking events.</p>",
            "highlights": {
              "new_members_count": 82,
              "top_circle": "Innovators Hub",
            },
          };
        } else if (endpoint == ApiEndpoints.activeImpactCycle) {
          mockData = {
            "cycle_name": "Q2 Impact Marathon",
            "start_date": "2026-04-01",
            "end_date": "2026-06-30",
            "user_progress_percentage": 75.0,
            "user_total_points": 1500,
            "target_points": 2000,
            "rank_in_cycle": 14,
          };
        }

        if (mockData != null) {
          final data = parser(mockData);
          navigator.push(MaterialPageRoute(builder: (_) => builder(data)));
        } else {
          throw Exception('Server returned status code 404');
        }
      } else {
        throw Exception('Server returned status code ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error fetching data for $endpoint: $e');
      final err = e.toString().replaceAll('Exception: ', '');
      if (navigator.mounted) {
        AppSnackBar.showError(
          navigator.context,
          'Failed to load details: $err',
        );
      }
    }
  }

  Future<void> _fetchAndNavigateList<T>(
    NavigatorState navigator, {
    required String endpoint,
    required T Function(Map<String, dynamic>) parser,
    required Widget Function(List<T>) builder,
  }) async {
    showDialog(
      context: navigator.context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final response = await ApiService().get(endpoint, requiresAuth: true);
      debugPrint(
        '[FCM-Nav] API Response for $endpoint: Status=${response.statusCode}, Body=${response.body}',
      );
      try {
        navigator.pop();
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final dataList = decoded['data'];
        if (dataList is List) {
          final list = dataList
              .map((json) => parser(Map<String, dynamic>.from(json as Map)))
              .toList();
          navigator.push(MaterialPageRoute(builder: (_) => builder(list)));
        } else if (dataList is Map && dataList['items'] is List) {
          final list = (dataList['items'] as List)
              .map((json) => parser(Map<String, dynamic>.from(json as Map)))
              .toList();
          navigator.push(MaterialPageRoute(builder: (_) => builder(list)));
        } else {
          throw Exception('Invalid data format in response');
        }
      } else if (response.statusCode == 404) {
        debugPrint(
          '[FCM-Nav] 404 returned. Using mock fallback list for $endpoint.',
        );
        List<Map<String, dynamic>>? mockList;
        if (endpoint == ApiEndpoints.circleCategories) {
          mockList = [
            {
              "category_id": "cat_it",
              "name": "Technology & SaaS",
              "circles_count": 14,
              "icon_slug": "cpu",
            },
            {
              "category_id": "cat_fin",
              "name": "Finance & Real Estate",
              "circles_count": 8,
              "icon_slug": "money",
            },
          ];
        }

        if (mockList != null) {
          final list = mockList
              .map((json) => parser(Map<String, dynamic>.from(json)))
              .toList();
          navigator.push(MaterialPageRoute(builder: (_) => builder(list)));
        } else {
          throw Exception('Server returned status code 404');
        }
      } else {
        throw Exception('Server returned status code ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[FCM-Nav] Error fetching list for $endpoint: $e');
      final err = e.toString().replaceAll('Exception: ', '');
      if (navigator.mounted) {
        AppSnackBar.showError(navigator.context, 'Failed to load list: $err');
      }
    }
  }
}
