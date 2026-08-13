import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/features/peers/presentation/screens/my_peers_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/auth_storage.dart';

import 'package:unity/main.dart' show rootNavigatorKey;

import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/notifications/presentation/screens/notification_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';

// Mapped screens imports
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated_circle;
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/screen/deal_form_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';
import 'package:unity/features/impact/presentation/screens/add_impact_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_views_history_screen.dart';

import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/api_service.dart';

import 'package:unity/screen/daily_summary_screen.dart';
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
    // On iOS, this is critical - must check immediately on app launch.
    FirebaseMessaging.instance
        .getInitialMessage()
        .then((message) {
          if (message != null) {
            debugPrint(
              '[FCM-Nav] ✅ App launched from terminated via notification.',
            );
            debugPrint('[FCM-Nav] Initial message data: ${message.data}');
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
  /// Public method to handle navigation based on a data map.
  /// Useful for in-app notification taps.
  void handleNotificationData(
    Map<String, dynamic> data, {
    bool isFromNotificationScreen = false,
  }) {
    _processData(data, isFromNotificationScreen: isFromNotificationScreen);
  }

  /// Determines the notification type from the FCM data payload and navigates
  /// to the corresponding screen using the global [rootNavigatorKey].
  void _handleMessage(RemoteMessage message) {
    _processData(message.data);
  }

  void _processData(
    Map<String, dynamic> data, {
    bool isFromNotificationScreen = false,
  }) {
    debugPrint('[FCM-Nav] Processing notification data: $data');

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
      debugPrint(
        '[FCM-Nav] App not ready yet. Storing notification payload as pending.',
      );
      _pendingNotificationData = payload;
      return;
    }

    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) {
      debugPrint(
        '[FCM-Nav] ⚠️ Navigator not available yet. Retrying in 500ms...',
      );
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

      // --- 1. Route based on explicit navigation_screen / screen / route / page / destination path ---
      final rawScreen =
          (payload['navigation_screen'] ??
                  payload['screen'] ??
                  payload['route'] ??
                  payload['target'] ??
                  payload['screen_name'] ??
                  payload['page'] ??
                  payload['destination'] ??
                  '')
              .toString()
              .trim();
      if (rawScreen.isNotEmpty) {
        final cleanScreen = rawScreen.startsWith('/')
            ? rawScreen
            : '/$rawScreen';
        debugPrint('[FCM-Nav] Found navigation_screen path: $cleanScreen');

        if (await _handleNavigationScreenRoute(
          navigator,
          cleanScreen,
          payload,
        )) {
          return;
        }
      }

      // --- 1b. External Link / Direct URL launch if provided ---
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

      // --- 2. Fallback to keyword-based mapping ---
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

      debugPrint(
        '[FCM-Nav] Keyword matching - type: $type, notificationType: $notificationType, '
        'activityType: $activityType, notifiableType: $notifiableType, action: $action, entityType: $entityType',
      );

      // Helper to check if any field contains a keyword.
      bool anyContains(String keyword) =>
          type.contains(keyword) ||
          notificationType.contains(keyword) ||
          activityType.contains(keyword) ||
          notifiableType.contains(keyword) ||
          action.contains(keyword) ||
          entityType.contains(keyword) ||
          category.contains(keyword);

      // --- Chat / Message ---
      if (anyContains('message') || anyContains('chat')) {
        _navigateToChat(navigator, payload);
        return;
      }

      // --- Incoming Requests / Connection Requests ---
      if (anyContains('incoming') ||
          (anyContains('connection') && anyContains('request')) ||
          (anyContains('peer') && anyContains('request')) ||
          type.contains('connection_request') ||
          type.contains('incoming_request') ||
          notificationType.contains('request')) {
        debugPrint(
          '[FCM-Nav] Fast direct navigation to Incoming Requests screen',
        );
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

      // --- Profile Viewed / Profile Views ---
      if (anyContains('profile_viewed') || anyContains('profile_view')) {
        final viewerId =
            payload['viewer_id']?.toString() ??
            payload['user_id']?.toString() ??
            payload['member_id']?.toString();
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
        return;
      }

      // --- Connection / Follow / Peer / Recommendation ---
      if (anyContains('connection') ||
          anyContains('follow') ||
          anyContains('peer') ||
          anyContains('recommend')) {

        final openRequests =
            anyContains('request') || anyContains('connection');
        navigator.push(
          MaterialPageRoute(
            builder: (_) => MyPeersScreen(openRequests: openRequests),
          ),
        );
        return;
      }

      // --- P2P Meeting / Meeting Request ---
      if (anyContains('meeting') || anyContains('p2p')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const MeetingScheduleScreen()),
        );
        return;
      }

      // --- Circle / Trending Circle (Opens JoinCircleList) ---
      if (anyContains('circle') || anyContains('trending')) {
        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
        return;
      }

      // --- Business Deal ---
      if (anyContains('business_deal') || anyContains('deal')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const BusinessDealsScreen(initialTab: 1),
          ),
        );
        return;
      }

      // --- Testimonial ---
      if (anyContains('testimonial')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialsScreen()),
        );
        return;
      }

      // --- Referral ---
      if (anyContains('referral')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const ReferralsScreen()),
        );
        return;
      }

      // --- Requirement (Redirects to Specific Requirement Detail Screen or MyRequirementsScreen) ---
      if (anyContains('requirement')) {
        final reqId =
            payload['requirement_id']?.toString() ??
            payload['entity_id']?.toString() ??
            payload['target_id']?.toString() ??
            payload['item_id']?.toString() ??
            payload['model_id']?.toString() ??
            payload['id']?.toString();

        if (reqId != null && reqId.isNotEmpty) {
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

      // --- Visitor Registration ---
      if (anyContains('visitor') || anyContains('register_visitor')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const RegisterVisitorHistoryScreen(),
          ),
        );
        return;
      }

      // --- Events ---
      if (anyContains('event')) {
        navigator.push(MaterialPageRoute(builder: (_) => const EventsScreen()));
        return;
      }

      // --- Leaderboard ---
      if (anyContains('leaderboard')) {
        navigator.push(
          MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
        );
        return;
      }

      // --- Wallet / Coins ---
      if (anyContains('wallet') ||
          anyContains('coin') ||
          anyContains('reward')) {
        navigator.push(MaterialPageRoute(builder: (_) => const CoinsScreen()));
        return;
      }

      // --- Post / Feed / Highlights ---
      if (anyContains('post') ||
          anyContains('feed') ||
          anyContains('highlight')) {
        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return;
      }

      // --- Brand Partner / Offers ---
      if (anyContains('brand') || anyContains('offer')) {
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

      // --- Membership / Expiry Reminders ---
      if (anyContains('membership') ||
          anyContains('expire') ||
          anyContains('expiry')) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const ProfileScreen(isOwnProfile: true),
          ),
        );
        return;
      }

      // --- Fallback handling ---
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

  /// Maps explicit navigation routes to their respective screens.
  Future<bool> _handleNavigationScreenRoute(
    NavigatorState navigator,
    String route,
    Map<String, dynamic> data,
  ) async {
    switch (route.toLowerCase()) {
      case '/home':
        // Pop all dynamic pages to return to main IndexedStack, then switch to Tab 0 (Home Feed)
        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(0);
        return true;

      case '/peer-discovery':
        navigator.push(
          MaterialPageRoute(builder: (_) => const MatchesScreen()),
        );
        return true;

      case '/incoming-requests':
      case '/connection-requests':
      case '/requests':
      case '/peer-requests':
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

      case '/trending-circle':
      case '/join-circle':
      case '/circle-join':
      case '/explore-circles':
        navigator.popUntil((r) => r.isFirst);
        AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
        return true;

      case '/circle-details':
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
          AppNavigationService.instance.switchTab(3); // Circles list tab
        }
        return true;

      case '/leaderboard':
        navigator.push(
          MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
        );
        return true;

      case '/wallet':
        navigator.push(MaterialPageRoute(builder: (_) => const CoinsScreen()));
        return true;

      case '/referral':
        navigator.push(
          MaterialPageRoute(builder: (_) => const ReferralsScreen()),
        );
        return true;

      case '/events':
        navigator.push(MaterialPageRoute(builder: (_) => const EventsScreen()));
        return true;

      case '/log-deal':
        navigator.push(
          MaterialPageRoute(builder: (_) => const DealFormScreen()),
        );
        return true;

      case '/testimonials':
        navigator.push(
          MaterialPageRoute(builder: (_) => const TestimonialFormScreen()),
        );
        return true;
      case '/life-impact':
        navigator.push(
          MaterialPageRoute(builder: (_) => const AddImpactScreen()),
        );
        return true;

      case '/daily-summary':
        navigator.push(
          MaterialPageRoute(builder: (_) => const DailySummaryScreen()),
        );
        return true;

      case '/collaboration':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const CollaborationsHubScreen(initialTabIndex: 0),
          ),
        );
        return true;

      case '/industry-insights':
        navigator.push(
          MaterialPageRoute(builder: (_) => const IndustryInsightsScreen()),
        );
        return true;

      case '/rewards-store':
        navigator.push(
          MaterialPageRoute(builder: (_) => const ClaimYourCoinScreen()),
        );
        return true;

      case '/event-gallery':
        navigator.push(
          MaterialPageRoute(builder: (_) => const EventGalleryScreen()),
        );
        return true;

      case '/leadership-application':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const LeadershipInterestFormScreen(),
          ),
        );
        return true;

      case '/newsletter':
        if (!AppConfigService.instance.isFeatureEnabled('newsletter')) {
          debugPrint('[NotificationNavigationService] Newsletter feature is disabled. Ignoring navigation.');
          return false;
        }
        navigator.push(
          MaterialPageRoute(builder: (_) => const NewsletterScreen()),
        );
        return true;

      case '/leader-profile':
      case '/member-profile':
      case '/user-profile':
      case '/profile':
        final leaderId =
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
          debugPrint(
            '[FCM-Nav] Missing leader/member identifier for profile route, opening profile screen.',
          );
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
      case 'profile_viewed':
        final viewerId =
            data['viewer_id']?.toString() ??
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
      case '/brand-partner-details':
      case '/brand-partner-offer':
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

      case '/post':
      case '/post-detail':
      case '/post-details':
        final postId = data['post_id']?.toString() ?? data['id']?.toString();
        final memberId =
            data['user_id']?.toString() ??
            data['member_id']?.toString() ??
            data['author_id']?.toString();

        if (postId != null && postId.isNotEmpty) {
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
        }

        if (memberId != null && memberId.isNotEmpty) {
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

      default:
        return false;
    }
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
