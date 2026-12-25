import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cache/app_cache_keys.dart';
import '../cache/hive_cache_store.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_environment.dart';
import '../network/dio_client.dart';
import '../router/app_router.dart';
import 'app_navigation_service.dart';
import '../../features/activity_planner/presentation/utils/planner_hub_tab.dart';
import '../../features/auth/data/models/referral_validation_model.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/scan_card/domain/utils/card_link.dart';
import '../../features/scan_card/domain/utils/card_vcard.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/utils/google_auth_helper.dart';
import '../../features/auth/presentation/utils/linkedin_auth_helper.dart';
import '../../features/events/domain/entities/event_entity.dart';
import '../../features/profile/domain/entities/profile_entity.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';

class DeepLinkService with WidgetsBindingObserver {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  void Function(Uri uri)? onLinkedInCallback;
  void Function(Uri uri)? onGoogleCallback;
  void Function({String? roomId, String? chapterId})? onPeersTalkLink;
  Uri? _lastHandledUri;
  DateTime? _lastHandledTime;

  static const List<String> canonicalCircleNames = [
    'Manufacturing & Engineering Circles',
    'Real Estate, Construction & Infrastructure',
    'Technology, IT & Digital Services Circles',
    'Healthcare, Wellness & Life Sciences Circles',
    'Education, Training & Skill Development Circles',
    'Events, Fashion, Apparel & Lifestyle Circles',
    'CSR, NGOs, Impact & Nation-Building Circle',
    'Franchise & Licensing Circles',
    'Sustainable & ESG Business',
    'Import, Export & Global Trade',
    'Startup Founders',
    'SME IPO Goal',
    'Investors',
    'Global Expansion (Cross-Border)',
    'MSME Entrepreneurs',
    'Family Business',
    'Young Entrepreneurs (Below 35)',
    'Leadership & Transformation',
    'Sustainable & ESG Goal',
  ];

  static String cleanForMatching(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'\s+circles?$'), '')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static String? matchDirectCircleName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final cleaned = cleanForMatching(raw);
    if (cleaned.isEmpty) return null;

    for (final name in canonicalCircleNames) {
      final cand = cleanForMatching(name);
      if (cleaned == cand || cleaned.contains(cand) || cand.contains(cleaned)) {
        return name;
      }
    }
    return null;
  }

  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  Uri? _pendingDeepLink;
  bool _isAppReadyForNavigation = false;
  bool _hasHandledOrQueuedDeepLinkInSession = false;
  final ValueNotifier<bool> deepLinkActiveNotifier = ValueNotifier<bool>(false);

  String? _queuedEventId;
  String? _queuedOccurrenceId;
  String? _queuedReferralCode;

  String? get queuedReferralCode => _queuedReferralCode;
  String? get queuedEventId => _queuedEventId;
  String? get queuedOccurrenceId => _queuedOccurrenceId;

  bool get hasPendingDeepLink => _pendingDeepLink != null;

  bool get shouldSuppressStartupPopups =>
      _hasHandledOrQueuedDeepLinkInSession ||
      _pendingDeepLink != null ||
      (_queuedEventId != null && _queuedEventId!.trim().isNotEmpty);

  bool _isValidDeepLinkUri(Uri uri) {
    if (uri.scheme.isNotEmpty ||
        uri.host.isNotEmpty ||
        uri.queryParameters.isNotEmpty) {
      return true;
    }
    final path = uri.path.trim();
    return path.isNotEmpty && path != '/';
  }

  void _markDeepLinkActive() {
    _hasHandledOrQueuedDeepLinkInSession = true;
    if (!deepLinkActiveNotifier.value) {
      deepLinkActiveNotifier.value = true;
    }
  }

  void routePeersTalkLink({String? roomId, String? chapterId}) {
    onPeersTalkLink?.call(roomId: roomId, chapterId: chapterId);
  }

  @visibleForTesting
  void resetDeepLinkSessionForTesting() {
    _hasHandledOrQueuedDeepLinkInSession = false;
    _isAppReadyForNavigation = false;
    _pendingDeepLink = null;
    _queuedEventId = null;
    _queuedOccurrenceId = null;
    _queuedReferralCode = null;
    _lastHandledUri = null;
    _lastHandledTime = null;
    deepLinkActiveNotifier.value = false;
  }

  Future<bool> hasPendingQueuedEvent() async {
    return _queuedEventId != null && _queuedEventId!.trim().isNotEmpty;
  }

  void queueReferralCode(String? code) {
    if (code != null && code.trim().isNotEmpty) {
      _queuedReferralCode = code.trim().toUpperCase();
    }
  }

  void clearQueuedReferralCode() {
    _queuedReferralCode = null;
  }

  void queueEvent(
    String? eventId, {
    String? occurrenceId,
    String? referralCode,
  }) {
    if (eventId != null && eventId.trim().isNotEmpty) {
      _queuedEventId = eventId.trim();
      _markDeepLinkActive();
    }
    if (occurrenceId != null && occurrenceId.trim().isNotEmpty) {
      _queuedOccurrenceId = occurrenceId.trim();
    }
    if (referralCode != null && referralCode.trim().isNotEmpty) {
      _queuedReferralCode = referralCode.trim().toUpperCase();
    }
  }

  void queuePendingEvent({
    required String eventId,
    String occurrenceId = '',
    String? referralCode,
  }) {
    queueEvent(eventId, occurrenceId: occurrenceId, referralCode: referralCode);
  }

  void clearQueue() {
    _queuedEventId = null;
    _queuedOccurrenceId = null;
    _queuedReferralCode = null;
  }

  void clearPendingQueuedEvent() => clearQueue();

  /// Called by SplashScreen / Base navigation once initial route (Home) is mounted
  void onAppReadyForNavigation() {
    _isAppReadyForNavigation = true;
    if (_pendingDeepLink != null) {
      final uri = _pendingDeepLink!;
      _pendingDeepLink = null;
      debugPrint('[DeepLinkService] Dispatching pending deep link: $uri');
      Future.delayed(const Duration(milliseconds: 350), () {
        _handleUriWithRetry(uri);
      });
    } else {
      Future.delayed(const Duration(milliseconds: 350), () {
        final navContext = navigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          checkAndDispatchPendingEvent(navContext);
        }
      });
    }
  }

  bool _hasConsumedInitialLink = false;

  /// Checks if an event was queued for deferred navigation before authentication/registration.
  Future<void> checkAndDispatchPendingEvent(BuildContext context) async {
    try {
      final token = await HiveCacheStore().get<String>(
        AppCacheBoxes.authBox,
        AppCacheKeys.authToken,
      );
      if (!context.mounted) return;
      final authState = context.read<AuthBloc>().state;
      final isAuthenticated =
          (token != null && token.trim().isNotEmpty) ||
          (authState is AuthAuthenticated || authState is AuthVerifySuccess);

      // Do not navigate unauthenticated users to the event screen; keep queued until they register/login
      if (!isAuthenticated) return;

      final eventId = _queuedEventId;
      if (eventId != null && eventId.trim().isNotEmpty) {
        final occId = _queuedOccurrenceId ?? '';

        // Clear the pending event cache so it only triggers once during this session
        clearPendingQueuedEvent();

        // Also clean up any legacy Hive keys if present
        try {
          await HiveCacheStore().delete(
            AppCacheBoxes.authBox,
            'pending_event_id',
          );
          await HiveCacheStore().delete(
            AppCacheBoxes.authBox,
            'pending_event_occurrence_id',
          );
          await HiveCacheStore().delete(
            AppCacheBoxes.authBox,
            'pending_event_referral_code',
          );
        } catch (_) {}

        debugPrint(
          '[DeepLinkService] 🚀 Navigating to queued pending event: $eventId (occ: $occId)',
        );
        final nav =
            navigatorKey.currentState ??
            (context.mounted ? Navigator.of(context) : null);
        nav?.pushNamed(
          AppRoutes.eventDetail,
          arguments: EventEntity(
            eventId: eventId.trim(),
            occurrenceId: occId.trim(),
            title: '',
            description: '',
            eventType: '',
            eventCategory: '',
            mode: '',
          ),
        );
      }
    } catch (e) {
      debugPrint('[DeepLinkService] Error dispatching pending event: $e');
    }
  }

  Future<void> init() async {
    _appLinks = AppLinks();
    WidgetsBinding.instance.addObserver(this);

    // 1. Handle app launch from terminated state (only once per session)
    try {
      if (!_hasConsumedInitialLink) {
        final initialUri = await _appLinks.getInitialLink();
        if (initialUri != null && _isValidDeepLinkUri(initialUri)) {
          _hasConsumedInitialLink = true;
          _markDeepLinkActive();
          debugPrint('[DeepLinkService] Initial URI received: $initialUri');
          if (_isAppReadyForNavigation) {
            _handleUriWithRetry(initialUri);
          } else {
            _pendingDeepLink = initialUri;
          }
        }
      }
    } catch (e) {
      debugPrint('[DeepLinkService] Error getting initial link: $e');
    }

    // 2. Handle links while app is running in background/foreground
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        if (!_isValidDeepLinkUri(uri)) return;
        _markDeepLinkActive();
        debugPrint('[DeepLinkService] Stream URI received: $uri');
        if (_isAppReadyForNavigation) {
          _handleUriWithRetry(uri);
        } else {
          _pendingDeepLink = uri;
        }
      },
      onError: (err) {
        debugPrint('[DeepLinkService] Stream error: $err');
      },
    );
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final uri = routeInformation.uri;
    debugPrint(
      '[DeepLinkService] 🧭 didPushRouteInformation intercepted: $uri',
    );
    if (_isValidDeepLinkUri(uri)) {
      _markDeepLinkActive();
      _handleIncomingPlatformUri(uri);
    }
    return true; // Crucial: tells WidgetsApp that the route is consumed so it won't push raw URI to Navigator!
  }

  @override
  Future<bool> didPushRoute(String route) async {
    debugPrint('[DeepLinkService] 🧭 didPushRoute intercepted: $route');
    try {
      final uri = Uri.parse(route);
      if (_isValidDeepLinkUri(uri)) {
        _markDeepLinkActive();
        _handleIncomingPlatformUri(uri);
      }
    } catch (_) {}
    return true;
  }

  /// Opens a link from inside the app, such as an app shortcut. It goes the
  /// same way as a link from outside: it waits if the app is not ready or the
  /// member is not signed in yet.
  void openUri(Uri uri) => _handleIncomingPlatformUri(uri);

  void _handleIncomingPlatformUri(Uri uri) {
    if (!_isValidDeepLinkUri(uri)) return;
    _markDeepLinkActive();
    if (_isAppReadyForNavigation) {
      _handleUriWithRetry(uri);
    } else {
      _pendingDeepLink = uri;
    }
  }

  void _handleUriWithRetry(Uri uri, {int retryCount = 0}) {
    if (!_isValidDeepLinkUri(uri)) return;
    _markDeepLinkActive();

    if (!_isAppReadyForNavigation) {
      _pendingDeepLink = uri;
      return;
    }

    final context = navigatorKey.currentContext;
    if (context == null) {
      if (retryCount < 12) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _handleUriWithRetry(uri, retryCount: retryCount + 1);
        });
      }
      return;
    }

    // Avoid double-processing the exact same URI fired within 1.5s (e.g. from app_links and didPushRouteInformation)
    final now = DateTime.now();
    if (retryCount == 0 &&
        _lastHandledUri == uri &&
        _lastHandledTime != null &&
        now.difference(_lastHandledTime!).inMilliseconds < 1500) {
      debugPrint(
        '[DeepLinkService] ⏭️ Skipping duplicate URI callback within 1.5s: $uri',
      );
      return;
    }
    _lastHandledUri = uri;
    _lastHandledTime = now;

    _handleUri(uri, context);
  }

  /// Strips the optional leading `/app` mount prefix (used by
  /// `https://peersglobal.com/app/...`) and empty segments.
  static List<String> normalizeDeepLinkSegments(Uri uri) {
    final raw = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (raw.isNotEmpty && raw.first.toLowerCase() == 'app') {
      return raw.sublist(1);
    }
    return raw;
  }

  Future<void> _handleUri(Uri uri, BuildContext context) async {
    debugPrint(
      '[DeepLinkService] Handling URI: $uri (path: ${uri.path}, host: ${uri.host}, query: ${uri.queryParameters})',
    );

    // ── Special Case: LinkedIn OAuth Deep Link Callback ──
    final isLinkedIn =
        uri.path.contains('linkedin') ||
        (uri.scheme == 'peersunity' &&
            (uri.host.contains('linkedin') || uri.path.contains('linkedin')));
    if (isLinkedIn) {
      debugPrint(
        '[DeepLinkService] 🔗 Intercepted LinkedIn OAuth deep link: $uri',
      );
      final code = uri.queryParameters['code'];
      if (onLinkedInCallback != null) {
        onLinkedInCallback!(uri);
      } else if (code != null && code.trim().isNotEmpty) {
        LinkedInAuthHelper.processOAuthCode(context, code.trim());
      }
      return;
    }

    // ── Special Case: Google OAuth Deep Link Callback ──
    final isGoogle =
        uri.path.contains('google') ||
        (uri.scheme == 'peersunity' &&
            (uri.host.contains('google') || uri.path.contains('google')));
    if (isGoogle) {
      debugPrint(
        '[DeepLinkService] 🔗 Intercepted Google OAuth deep link: $uri',
      );
      final code = uri.queryParameters['code'];
      if (onGoogleCallback != null) {
        onGoogleCallback!(uri);
      } else if (code != null && code.trim().isNotEmpty) {
        GoogleAuthHelper.processOAuthCode(context, code.trim());
      }
      return;
    }

    // ── Special Case: Leadership Selection Deep Links ──
    final lowerPath = uri.path.toLowerCase();
    if (lowerPath.contains('/leadership/') ||
        lowerPath.contains('/candidate/votes')) {
      final nav = navigatorKey.currentState ?? Navigator.of(context);
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      final lastId = segments.isNotEmpty ? segments.last : '';
      if (lowerPath.contains('/leadership/creative/') && lastId.isNotEmpty) {
        nav.pushNamed(
          AppRoutes.leadershipTracker,
          arguments: {'nominationId': lastId},
        );
        return;
      }
      if (lowerPath.contains('/leadership/form-2/') && lastId.isNotEmpty) {
        nav.pushNamed(
          AppRoutes.leadershipForm2,
          arguments: {'nominationId': lastId},
        );
        return;
      }
      if (lowerPath.contains('/candidate/votes')) {
        nav.pushNamed(AppRoutes.leadershipHub);
        return;
      }
      nav.pushNamed(AppRoutes.leadershipHub);
      return;
    }

    // ── Special Case: Speed Networking Live Activity / Sticky Notification Deep Link ──
    final isSpeedCollabLink =
        uri.host.toLowerCase() == 'speed-collaboration' ||
        uri.host.toLowerCase() == 'speed_collaboration' ||
        uri.path.toLowerCase().contains('speed-collaboration') ||
        uri.path.toLowerCase().contains('speed_collaboration');
    if (isSpeedCollabLink) {
      final eventId =
          (uri.queryParameters['event_id'] ?? uri.queryParameters['id'] ?? '')
              .trim();
      final nav = navigatorKey.currentState ?? Navigator.of(context);
      nav.pushNamed(
        AppRoutes.speedNetworkingLobby,
        arguments: eventId.isNotEmpty ? {'eventId': eventId} : null,
      );
      return;
    }

    String? type = uri.queryParameters['type'];
    String? id = uri.queryParameters['id'];
    String? ref = uri.queryParameters['ref'] ?? uri.queryParameters['code'];
    String? tab = uri.queryParameters['tab'];

    final segments = normalizeDeepLinkSegments(uri);

    // Group Meeting: peersunity://group-meeting/{id}
    if (uri.host.toLowerCase() == 'group-meeting' && segments.isNotEmpty) {
      type = 'group_meeting';
      // The first invitations had an extra `table/` before the ID.
      id = segments.last;
    }

    // Handle path-based links
    if (type == null || type.isEmpty) {
      if (uri.scheme != 'http' &&
          uri.scheme != 'https' &&
          {
            'peers-talk',
            'peers_talk',
            'talk',
          }.contains(uri.host.toLowerCase())) {
        type = 'peers_talk';
        if (segments.length > 1 &&
            {'room', 'invite'}.contains(segments.first.toLowerCase())) {
          type = 'peers_talk_room';
          id = segments[1];
        } else if (segments.isNotEmpty &&
            {'chapters', 'chapter'}.contains(segments.first.toLowerCase())) {
          type = 'peers_talk_chapters';
          if (segments.length > 1) id = segments[1];
        } else if (segments.isNotEmpty) {
          id = segments.first;
        }
      }
    }
    if (type == null || type.isEmpty) {
      if (segments.isNotEmpty) {
        final first = segments.first.toLowerCase();
        if (first == 'share') {
          type = uri.queryParameters['type'];
        } else if (first == 'peers-talk' || first == 'peerstalk') {
          final second = segments.length > 1 ? segments[1].toLowerCase() : '';
          if (second == 'chapters' || second == 'chapter') {
            type = 'peers_talk_chapters';
            if (segments.length > 2) id = segments[2];
          } else if (second == 'room' || second == 'invite') {
            type = 'peers_talk_room';
            if (segments.length > 2) id = segments[2];
          } else {
            type = 'peers_talk';
            if (segments.length > 1) id = segments[1];
          }
        } else if (first == 'register' ||
            first == 'invite' ||
            first == 'join') {
          type = 'register';
          if (segments.length > 1) {
            ref = segments[1];
          }
        } else if (first == 'profile' ||
            first == 'peer_profile' ||
            first == 'peer' ||
            first == 'member' ||
            first == 'user') {
          if (segments.length > 1) {
            type = 'peer_profile';
            id = segments[1];
          } else {
            type = 'profile';
          }
        } else if (first == 'post' || first == 'posts') {
          type = 'post';
          if (segments.length > 1) {
            id = segments[1];
          }
        } else if (first == 'ask' ||
            first == 'asks' ||
            first == 'open_asks' ||
            first == 'open_ask') {
          type = 'ask';
          if (segments.length > 1) {
            id = segments[1];
          }
        } else {
          type = first;
          if (segments.length > 1 && (id == null || id.isEmpty)) {
            id = segments[1];
          }
        }
      }
    }

    // Fallback to host for custom scheme links: peersunity://peer_profile?id=...
    final scheme = uri.scheme.toLowerCase();
    if (type == null || type.isEmpty) {
      if (scheme != 'http' && scheme != 'https') {
        type = uri.host;
        if (segments.isNotEmpty && (id == null || id.isEmpty)) {
          id = segments.first;
        }
      } else {
        type = '';
      }
    }

    String? getFirstNonEmptyParam(List<String> keys) {
      for (final key in keys) {
        final val = uri.queryParameters[key]?.trim();
        if (val != null && val.isNotEmpty) return val;
      }
      return null;
    }

    if (id == null || id.isEmpty) {
      id = getFirstNonEmptyParam([
        'id',
        'event_id',
        'eventId',
        'occurrence_id',
        'occurrenceId',
        'profile_id',
        'peer_id',
        'member_id',
        'user_id',
        'peerId',
        'profileId',
        'memberId',
        'userId',
        'post_id',
        'postId',
        'circle_id',
        'circleId',
        'order_id',
        'orderId',
        'product_id',
        'productId',
        'room_id',
        'roomId',
        'chapter_id',
        'chapterId',
      ]);
    }

    final cleanId = id?.replaceAll('/', '').trim();
    final cleanType = type.toLowerCase().replaceAll('-', '_').trim();

    final token = await HiveCacheStore().get<String>(
      AppCacheBoxes.authBox,
      AppCacheKeys.authToken,
    );
    final navContext = navigatorKey.currentContext ?? context;
    if (!navContext.mounted) return;
    final authState = navContext.read<AuthBloc>().state;
    final isAuthenticated =
        (token != null && token.trim().isNotEmpty) ||
        (authState is AuthAuthenticated || authState is AuthVerifySuccess);

    void routeToRegister({String? referralCode}) {
      try {
        final nav =
            navigatorKey.currentState ??
            (navContext.mounted ? Navigator.of(navContext) : null);
        nav?.pushNamedAndRemoveUntil(AppRoutes.welcome, (route) => false);
        nav?.pushNamed(AppRoutes.register, arguments: referralCode);
      } catch (e) {
        debugPrint('[DeepLinkService] Navigation error for register: $e');
      }
    }

    void safePush(String routeName, {Object? arguments}) {
      try {
        final nav =
            navigatorKey.currentState ??
            (navContext.mounted ? Navigator.of(navContext) : null);
        nav?.pushNamed(routeName, arguments: arguments);
      } catch (e) {
        debugPrint('[DeepLinkService] Navigation error for $routeName: $e');
      }
    }

    final explicitCircleParam =
        uri.queryParameters['circle_name'] ??
        uri.queryParameters['circleName'] ??
        uri.queryParameters['circle'];

    final circleCandidate =
        explicitCircleParam ??
        uri.queryParameters['name'] ??
        uri.queryParameters['category'] ??
        cleanId;

    const circleRouteTypes = {
      'circle',
      'circles',
      'circles_screen',
      'my_circles',
      'circle_screen',
      'circle_details',
      'join_circle',
      'joincircle',
      'discover_my_circle',
      'discover_circle',
      'explore_circle',
      'explore_circles',
      'explore_circle_screen',
      'explore_all_circles',
      'explore_all_circles_screen',
      'browse_all_circles',
      'browse_circles',
      'find_circle',
      'find_circles',
      'find_your_circle',
      'find_your_circles',
      'explore_circles_chapters',
      'explore_circles_and_chapters',
    };

    if (explicitCircleParam != null || circleRouteTypes.contains(cleanType)) {
      final matchedCircle = matchDirectCircleName(circleCandidate);
      if (matchedCircle != null) {
        debugPrint(
          '[DeepLinkService] 🎯 Direct circle deep link detected: $matchedCircle',
        );
        safePush(
          AppRoutes.circles,
          arguments: {
            'initialTabIndex': 1,
            'highlightCircleName': matchedCircle,
          },
        );
        return;
      }
    }

    switch (cleanType) {
      case 'group_meeting':
        if (!isAuthenticated) {
          routeToRegister(referralCode: ref);
        } else if (cleanId != null && cleanId.isNotEmpty) {
          safePush(AppRoutes.groupMeeting, arguments: cleanId);
        } else {
          safePush(AppRoutes.groupMeetings);
        }
        break;

      case 'peers_talk':
      case 'peers_talk_room':
      case 'peers_talk_invitation':
      case 'peers_talk_speaker_invite':
      case 'talk':
      case 'talk_room':
      case 'talk_invitation':
        if (!isAuthenticated) {
          routeToRegister(referralCode: ref);
        } else if (onPeersTalkLink != null) {
          final roomId =
              getFirstNonEmptyParam(['room_id', 'roomId', 'room', 'id']) ??
              cleanId;
          final chapterId = getFirstNonEmptyParam(['chapter_id', 'chapterId']);
          onPeersTalkLink!(roomId: roomId, chapterId: chapterId);
        } else {
          safePush(AppRoutes.highlights);
        }
        break;

      case 'peers_talk_chapters':
      case 'talk_chapters':
      case 'chapter_rooms':
        if (!isAuthenticated) {
          routeToRegister(referralCode: ref);
        } else {
          onPeersTalkLink?.call(
            chapterId:
                getFirstNonEmptyParam(['chapter_id', 'chapterId']) ?? cleanId,
          );
        }
        break;

      // Store & Orders
      case 'store':
      case 'peers_store':
      case 'peer_store':
        if (cleanId == 'orders' || cleanId == 'my_orders') {
          safePush(AppRoutes.myOrders);
        } else if (cleanId == 'cart') {
          safePush(AppRoutes.storeCart);
        } else if (cleanId == 'wishlist') {
          safePush(AppRoutes.storeWishlist);
        } else if (cleanId == 'products' || cleanId == 'catalog') {
          safePush(AppRoutes.productList);
        } else if (cleanId != null && cleanId.isNotEmpty) {
          safePush(AppRoutes.productDetail, arguments: cleanId);
        } else {
          safePush(AppRoutes.storeHome);
        }
        break;

      case 'store_order':
      case 'order':
      case 'orders':
      case 'my_orders':
      case 'order_detail':
        if (cleanId != null &&
            cleanId.isNotEmpty &&
            cleanId != 'orders' &&
            cleanId != 'my_orders') {
          safePush(AppRoutes.orderDetail, arguments: cleanId);
        } else {
          safePush(AppRoutes.myOrders);
        }
        break;

      case 'store_product':
      case 'product':
      case 'product_detail':
        if (cleanId != null && cleanId.isNotEmpty) {
          safePush(AppRoutes.productDetail, arguments: cleanId);
        } else {
          safePush(AppRoutes.productList);
        }
        break;

      case 'cart':
      case 'store_cart':
        safePush(AppRoutes.storeCart);
        break;

      case 'wishlist':
      case 'store_wishlist':
        safePush(AppRoutes.storeWishlist);
        break;

      case 'login':
      case 'verify_otp':
      case 'verify_and_enter':
        if (isAuthenticated) {
          safePush(AppRoutes.home);
        } else {
          safePush(AppRoutes.login);
        }
        break;

      case 'home':
      case 'unity':
      case 'app_unity':
      case 'feed':
      case 'enter_unity':
      case 'open_unity':
      case 'explore_mission':
      case 'mission':
        final homeNav =
            navigatorKey.currentState ??
            (navContext.mounted ? Navigator.of(navContext) : null);
        if (homeNav != null && homeNav.canPop()) {
          homeNav.popUntil((route) => route.isFirst);
        } else {
          safePush(AppRoutes.home);
        }
        break;

      case 'post':
      case 'posts':
        safePush(AppRoutes.home, arguments: cleanId);
        break;

      case 'create_post':
      case 'share_my_win':
      case 'share_win':
      case 'post_win':
        safePush(AppRoutes.createPost);
        break;

      case 'business_win':
      case 'celebrate':
        if (cleanId != null && cleanId.isNotEmpty) {
          safePush(AppRoutes.home, arguments: cleanId);
        } else {
          safePush(AppRoutes.businessDeals);
        }
        break;

      case 'intro':
      case 'intros':
      case 'short':
      case 'shorts':
      case 'intro_video':
      case 'pitch_video':
      case 'peer_intro':
        final peerIdParam =
            uri.queryParameters['peer_id'] ??
            uri.queryParameters['peerId'] ??
            uri.queryParameters['user_id'];
        safePush(
          AppRoutes.shorts,
          arguments: {'videoId': cleanId, 'peerId': peerIdParam},
        );
        break;

      // 2. Peers / Connections / Matches
      case 'peers':
      case 'peers_screen':
      case 'my_peers':
      case 'my_peer':
        safePush(
          AppRoutes.peers,
          arguments: {'initialTabIndex': int.tryParse(tab ?? '') ?? 1},
        );
        break;

      case 'discover_peers':
      case 'explore_peers':
      case 'all_peers':
        safePush(
          AppRoutes.peers,
          arguments: {'initialTabIndex': int.tryParse(tab ?? '') ?? 0},
        );
        break;

      case 'become_a_peer':
      case 'become_a_peer_screen':
      case 'become_peer':
        if (!isAuthenticated) {
          routeToRegister(referralCode: ref);
        } else {
          safePush(AppRoutes.membershipPaywall);
        }
        break;

      case 'peer_search_by_districts':
      case 'peer_search_by_districts_screen':
      case 'peer_search_by_district':
      case 'peer_districts':
      case 'districts':
        ProfileEntity? profileForDistrict;
        try {
          profileForDistrict = navContext.read<ProfileBloc>().state.profile;
        } catch (_) {}
        final rawDistrict =
            (uri.queryParameters['district'] ??
                    uri.queryParameters['city'] ??
                    uri.queryParameters['query'] ??
                    uri.queryParameters['search'] ??
                    cleanId)
                ?.trim();
        final fallbackDistrict =
            (profileForDistrict?.city?.name.trim().isNotEmpty == true)
            ? profileForDistrict!.city!.name.trim()
            : profileForDistrict?.businessCity?.trim();
        final districtQuery = (rawDistrict != null && rawDistrict.isNotEmpty)
            ? rawDistrict
            : fallbackDistrict;
        safePush(
          AppRoutes.peers,
          arguments: {
            'initialTabIndex': 0,
            if (districtQuery != null && districtQuery.isNotEmpty)
              'searchQuery': districtQuery,
          },
        );
        break;

      case 'peer_search_by_states':
      case 'peer_search_by_states_screen':
      case 'peer_search_by_state':
      case 'peer_states':
      case 'states':
        ProfileEntity? profileForState;
        try {
          profileForState = navContext.read<ProfileBloc>().state.profile;
        } catch (_) {}
        final rawState =
            (uri.queryParameters['state'] ??
                    uri.queryParameters['query'] ??
                    uri.queryParameters['search'] ??
                    cleanId)
                ?.trim();
        String? extractFormattedState(String? formatted) {
          if (formatted == null || !formatted.contains(',')) return null;
          final parts = formatted
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          return parts.length >= 2 ? parts[1] : null;
        }

        final fallbackState =
            (profileForState?.state?.trim().isNotEmpty == true)
            ? profileForState!.state!.trim()
            : ((profileForState?.businessState?.trim().isNotEmpty == true)
                  ? profileForState!.businessState!.trim()
                  : extractFormattedState(
                      profileForState?.city?.formattedLocation,
                    ));
        final stateQuery = (rawState != null && rawState.isNotEmpty)
            ? rawState
            : fallbackState;
        safePush(
          AppRoutes.peers,
          arguments: {
            'initialTabIndex': 0,
            if (stateQuery != null && stateQuery.isNotEmpty)
              'searchQuery': stateQuery,
          },
        );
        break;

      case 'peer_search_by_community':
      case 'peer_search_by_community_screen':
      case 'peer_community':
      case 'community':
        final communityQuery =
            uri.queryParameters['community'] ??
            uri.queryParameters['query'] ??
            uri.queryParameters['search'] ??
            cleanId;
        safePush(
          AppRoutes.peers,
          arguments: {
            'initialTabIndex': 0,
            if (communityQuery != null && communityQuery.isNotEmpty)
              'searchQuery': communityQuery,
          },
        );
        break;

      // Home screen shortcuts and widgets: peersunity://record_meeting and
      // peersunity://todo.
      case 'record_meeting':
      case 'meeting_recorder':
        safePush(AppRoutes.recordMeeting);
        break;

      case 'todo':
      case 'todo_list':
      case 'to_do':
        safePush(AppRoutes.activityPlanner, arguments: PlannerHubTab.today);
        break;

      case 'peers_activity':
      case 'activity_planner':
        safePush(AppRoutes.activityPlanner);
        break;

      case 'card':
      case 'c':
      case 'business_card':
      case 'scan_card':
        if (cleanId == null || cleanId.isEmpty) {
          // Only one scanner at a time: a second Scan Card screen would fight
          // the first for the camera. Any Scan Card screen already on top is
          // replaced by a fresh one.
          try {
            final nav = navigatorKey.currentState ??
                (navContext.mounted ? Navigator.of(navContext) : null);
            nav?.pushNamedAndRemoveUntil(
              AppRoutes.scanCard,
              (route) => route.settings.name != AppRoutes.scanCard,
            );
          } catch (e) {
            debugPrint('[DeepLinkService] Navigation error for scan card: $e');
          }
        } else {
          safePush(
            AppRoutes.scanCardPreview,
            arguments: AppEnvironment.getCardDeepLink(cleanId),
          );
        }
        break;

      case 'peer_profile':
      case 'member_profile':
      case 'peer':
      case 'member':
      case 'user':
      case 'user_profile':
      case 'view_peer':
      case 'meet_this_peer':
      case 'peer_spotlight':
      case 'send_wishes':
      case 'birthday':
        if (cleanId != null && cleanId.isNotEmpty) {
          final currentProfile = navContext.read<ProfileBloc>().state.profile;
          final currentUserId =
              currentProfile?.id ?? navContext.read<AuthBloc>().state.user?.id;
          final currentRefCode = currentProfile?.referralCode?.trim();
          if (cleanId == currentUserId ||
              (currentRefCode != null &&
                  currentRefCode.isNotEmpty &&
                  cleanId.toLowerCase() == currentRefCode.toLowerCase())) {
            safePush(AppRoutes.profile);
          } else {
            safePush(AppRoutes.peerProfile, arguments: cleanId);
          }
        } else {
          safePush(AppRoutes.peers);
        }
        break;

      case 'profile':
      case 'my_profile':
        if (cleanId != null && cleanId.isNotEmpty) {
          final currentProfile = navContext.read<ProfileBloc>().state.profile;
          final currentUserId =
              currentProfile?.id ?? navContext.read<AuthBloc>().state.user?.id;
          final currentRefCode = currentProfile?.referralCode?.trim();
          if (cleanId == currentUserId ||
              (currentRefCode != null &&
                  currentRefCode.isNotEmpty &&
                  cleanId.toLowerCase() == currentRefCode.toLowerCase())) {
            safePush(AppRoutes.profile);
          } else {
            safePush(AppRoutes.peerProfile, arguments: cleanId);
          }
        } else {
          safePush(AppRoutes.profile);
        }
        break;

      case 'matches':
      case 'one_to_one':
      case 'find_a_peer':
      case 'matchmaking':
        safePush(AppRoutes.matches);
        break;

      case 'near_me':
      case 'nearme':
      case 'nearby':
        // Near Me is a sub tab of the Peers tab in Home, not its own screen.
        try {
          final nav = navigatorKey.currentState ??
              (navContext.mounted ? Navigator.of(navContext) : null);
          if (nav != null) AppNavigationService.instance.openNearMe(nav);
        } catch (e) {
          debugPrint('[DeepLinkService] Navigation error for near me: $e');
        }
        break;

      case 'connections':
      case 'my_connections':
        safePush(AppRoutes.connections);
        break;

      case 'requests':
      case 'peer_requests':
      case 'connection_requests':
      case 'view_connection':
      case 'new_connection':
        safePush(AppRoutes.peerRequests);
        break;

      case 'chat':
      case 'chats':
      case 'direct_chat':
      case 'start_conversation':
      case 'connect':
      case 'connect_with_peers':
      case 'connect_with_a_peer':
      case 'connect_with_peer':
      case 'connection_accepted':
        final chatIdParam =
            uri.queryParameters['chat_id'] ??
            uri.queryParameters['chatId'] ??
            uri.queryParameters['conversation_id'];
        final peerIdParam =
            uri.queryParameters['peer_id'] ??
            uri.queryParameters['peerId'] ??
            uri.queryParameters['user_id'] ??
            uri.queryParameters['userId'];
        if ((chatIdParam != null && chatIdParam.trim().isNotEmpty) ||
            (peerIdParam != null && peerIdParam.trim().isNotEmpty)) {
          safePush(
            AppRoutes.directChat,
            arguments: {
              if (chatIdParam != null && chatIdParam.trim().isNotEmpty)
                'chat_id': chatIdParam.trim(),
              if (peerIdParam != null && peerIdParam.trim().isNotEmpty)
                'peer_id': peerIdParam.trim(),
            },
          );
        } else if (cleanId != null && cleanId.isNotEmpty) {
          safePush(
            AppRoutes.directChat,
            arguments: cleanId.startsWith('chat_')
                ? {'chat_id': cleanId}
                : {'peer_id': cleanId},
          );
        } else {
          safePush(AppRoutes.chatList);
        }
        break;

      // 3. Profile & Profile Editing
      case 'edit_profile':
      case 'edit_profile_overview':
      case 'complete_profile':
      case 'complete_my_profile':
      case 'update_profile':
        safePush(AppRoutes.editProfileOverview);
        break;

      case 'edit_personal_info':
      case 'add_photo':
      case 'your_face':
        safePush(AppRoutes.editPersonalInfo);
        break;

      case 'edit_business_info':
      case 'your_business':
      case 'update_business':
        safePush(AppRoutes.editBusinessInfo);
        break;

      case 'edit_interests_goals':
      case 'how_i_can_help':
      case 'interests_goals':
      case 'update_how_i_can_help':
        safePush(AppRoutes.editInterestsGoals);
        break;

      case 'edit_social_links':
        safePush(AppRoutes.editSocialLinks);
        break;

      case 'edit_media_portfolio':
        safePush(AppRoutes.editMediaPortfolio);
        break;

      case 'welcome_creative':
      case 'share_my_creative':
      case 'share_creative':
        safePush(AppRoutes.welcomeCreative);
        break;

      // 4. Circles
      case 'circles':
      case 'circles_screen':
      case 'my_circles':
      case 'circle':
      case 'circle_screen':
      case 'explore_my_circle':
      case 'enter_my_circle':
      case 'connect_with_circle':
      case 'join_my_circle':
      case 'circle_meeting':
      case 'join_circle_meeting':
      case 'celebrate_circle':
      case 'circle_anniversary':
      case 'circle_moment':
        safePush(AppRoutes.circles, arguments: {'initialTabIndex': 0});
        break;

      case 'circle_details':
        safePush(AppRoutes.circles);
        break;

      case 'join_circle':
      case 'joincircle':
      case 'explore_circle':
      case 'explore_circles':
      case 'explore_circle_screen':
      case 'explore_all_circles':
      case 'explore_all_circles_screen':
      case 'browse_all_circles':
      case 'browse_circles':
      case 'find_circle':
      case 'find_circles':
      case 'find_your_circle':
      case 'find_your_circles':
      case 'explore_circles_chapters':
      case 'explore_circles_and_chapters':
      case 'discover_my_circle':
      case 'discover_circle':
        safePush(AppRoutes.circles, arguments: {'initialTabIndex': 1});
        break;

      case 'browse_industry_circles':
      case 'browse_industry_circles_screen':
      case 'browse_all_industry_circles':
      case 'industry_circles':
        safePush(
          AppRoutes.circles,
          arguments: {
            'initialTabIndex': 1,
            'highlightCircleName': 'Manufacturing & Engineering Circles',
          },
        );
        break;

      case 'browser_purpose_corcles':
      case 'browser_purpose_corcles_screen':
      case 'browser_purpose_circles':
      case 'browser_purpose_circles_screen':
      case 'browse_purpose_circles':
      case 'explore_10_purpose_circle':
      case 'explore_10_purpose_circle_screen':
      case 'purpose_circles':
        safePush(
          AppRoutes.circles,
          arguments: {
            'initialTabIndex': 1,
            'highlightCircleName': 'Startup Founders',
          },
        );
        break;

      // 5. Stories & Certifications
      case 'vyapaar_jagat_story':
      case 'share_story':
      case 'share_my_story':
      case 'read_story':
      case 'peer_story':
      case 'explore_media':
      case 'media_opportunity':
      case 'media':
      case 'story':
        safePush(AppRoutes.vyapaarJagatStory);
        break;

      case 'leadership_certificate':
      case 'leadership_certification':
        safePush(AppRoutes.leadershipCertificate);
        break;

      case 'entrepreneur_certificate':
      case 'entrepreneur_certification':
        safePush(AppRoutes.entrepreneurCertificate);
        break;

      case 'certification':
      case 'certificate':
      case 'certificates':
      case 'certifications':
      case 'certification_approved':
      case 'view_my_certificate':
      case 'my_certificate':
        final certType =
            (uri.queryParameters['certification_type'] ??
                    uri.queryParameters['cert_type'] ??
                    uri.queryParameters['type'] ??
                    '')
                .toLowerCase();
        if (certType.contains('leader')) {
          safePush(AppRoutes.leadershipCertificate);
        } else {
          safePush(AppRoutes.entrepreneurCertificate);
        }
        break;

      // 6. Post Ask / Requirements / Give First
      case 'collaboration_ask':
      case 'ask_form':
        safePush(AppRoutes.collaborationAsk);
        break;

      case 'post_ask':
      case 'post_requirement':
      case 'add_ask':
      case 'ask_peers':
      case 'ask_your_peers':
        safePush(AppRoutes.postAsk);
        break;

      case 'ask':
      case 'asks':
      case 'open_asks':
      case 'open_ask':
      case 'requirement':
      case 'requirements':
      case 'open_requirement':
      case 'open_requirements':
      case 'give_first':
      case 'help_peer':
      case 'help_a_peer':
      case 'help_this_peer':
      case 'peer_needs_help':
      case 'make_an_impact':
      case 'make_impact':
        final normalizedAskTab = tab?.toLowerCase().trim();
        final askInitialTab =
            (normalizedAskTab == 'my' || normalizedAskTab == '0')
            ? 0
            : ((normalizedAskTab == '2' || normalizedAskTab == 'leaderboard')
                  ? 2
                  : 1);
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTab': askInitialTab,
            if (cleanId != null && cleanId.isNotEmpty)
              'highlightAskId': cleanId,
          },
        );
        break;

      case 'my_asks':
      case 'my_requirements':
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTab': 0,
            if (cleanId != null && cleanId.isNotEmpty)
              'highlightAskId': cleanId,
          },
        );
        break;

      // 7. Collaborations / Sales / Opportunities
      case 'collaborations':
      case 'collaboration':
      case 'explore_collaboration':
      case 'explore_opportunities':
      case 'open_collaboration':
      case 'sales':
      case 'opportunities':
        final normalizedCollabTab = tab?.toLowerCase().trim();
        final collabTab =
            (normalizedCollabTab == 'my' || normalizedCollabTab == '0')
            ? 0
            : ((normalizedCollabTab == '2' ||
                      normalizedCollabTab == 'leaderboard')
                  ? 2
                  : 1);
        safePush(AppRoutes.collaborations, arguments: collabTab);
        break;

      case 'apply_collaboration':
      case 'post_collaboration':
      case 'add_collaboration':
        safePush(AppRoutes.addCollaboration);
        break;

      case 'collaboration_history':
        safePush(AppRoutes.collaborations, arguments: 2);
        break;

      // 8. Events
      case 'event':
      case 'event_detail':
      case 'event_qr':
      case 'event_pass':
      case 'join_event':
      case 'view_event':
        if (cleanId != null && cleanId.isNotEmpty) {
          final occId =
              uri.queryParameters['occurrence_id']?.trim() ??
              uri.queryParameters['occurrenceId']?.trim() ??
              '';

          if (ref != null && ref.trim().isNotEmpty) {
            final cleanRef = ref.trim().toUpperCase();
            queueReferralCode(cleanRef);
            try {
              await HiveCacheStore().set(
                AppCacheBoxes.authBox,
                'pending_event_referral_code',
                cleanRef,
              );
              await HiveCacheStore().set(
                AppCacheBoxes.authBox,
                'pending_referral_code',
                cleanRef,
              );
            } catch (_) {}
          }

          if (!isAuthenticated) {
            queuePendingEvent(
              eventId: cleanId,
              occurrenceId: occId,
              referralCode: ref,
            );

            debugPrint(
              '[DeepLinkService] 🔒 User not authenticated -> Queued event $cleanId and redirecting cleanly to Register (ref: $ref)',
            );
            routeToRegister(referralCode: ref);
            return;
          }

          // User is authenticated -> clear pending event ID (while keeping referral attribution) and navigate directly
          _queuedEventId = null;
          _queuedOccurrenceId = null;
          safePush(
            AppRoutes.eventDetail,
            arguments: EventEntity(
              eventId: cleanId,
              occurrenceId: occId,
              title: '',
              description: '',
              eventType: '',
              eventCategory: '',
              mode: '',
            ),
          );
        } else {
          if (!isAuthenticated) {
            routeToRegister(referralCode: ref);
          } else {
            safePush(AppRoutes.events);
          }
        }
        break;

      case 'events':
      case 'gallery':
      case 'event_gallery':
      case 'meet_in_person':
      case 'view_events':
        safePush(AppRoutes.events);
        break;

      case 'event_videos':
      case 'videos':
      case 'watch_circle':
      case 'watch_the_circle':
        safePush(AppRoutes.eventVideos);
        break;

      // 9. Tutorials / Resources / Circulars
      case 'tutorials':
      case 'learn':
      case 'learning':
      case 'training':
      case 'explore_learning':
      case 'start_learning':
        safePush(AppRoutes.tutorials);
        break;

      case 'circulars':
      case 'resources':
      case 'documents':
      case 'find_resources':
      case 'explore_resource':
      case 'share_resource':
        safePush(AppRoutes.circulars);
        break;

      // 10. Impact / LSR / Leaderboard
      case 'life_impact':
      case 'life_impact_screen':
      case 'life_impact_score':
      case 'life_impact_score_screen':
      case 'impact':
      case 'my_impact':
      case 'view_my_impact':
      case 'impact_milestone':
      case 'impact_score':
      case 'live_impact':
      case 'live_impacted':
      case 'become_a_life_impactor':
      case 'become_a_life_impactor_screen':
      case 'become_life_impactor':
        safePush(AppRoutes.lifeImpact, arguments: 0);
        break;

      case 'impact_leaderboard':
        safePush(AppRoutes.impactLeaderboard);
        break;

      case 'leaderboard':
      case 'coins_leaderboard':
      case 'see_peer_standing':
      case 'see_peer_standing_screen':
      case 'peer_standing':
      case 'standing':
        safePush(AppRoutes.leaderboard, arguments: 0);
        break;

      case 'coins':
      case 'coins_wallet':
      case 'claim_coins':
      case 'my_coins':
        safePush(AppRoutes.coins);
        break;

      case 'badges_lives_impacted':
      case 'badge_lives_impacted':
      case 'my_badges_lives_impacted':
      case 'lives_impacted_badges':
      case 'lives_impacted_badge':
      case 'life_impact_badges':
      case 'life_impact_badge':
        final targetUserId =
            uri.queryParameters['user_id'] ??
            uri.queryParameters['userId'] ??
            uri.queryParameters['peer_id'] ??
            uri.queryParameters['peerId'];
        safePush(
          AppRoutes.badges,
          arguments: {
            'initialTabIndex': 0,
            if (targetUserId != null && targetUserId.trim().isNotEmpty)
              'userId': targetUserId.trim(),
          },
        );
        break;

      case 'badges_peers_introduced':
      case 'badge_peers_introduced':
      case 'my_badges_peers_introduced':
      case 'peers_introduced_badges':
      case 'peers_introduced_badge':
      case 'peer_introduced_badges':
      case 'peer_introduced_badge':
      case 'introduced_peers_badges':
      case 'introduced_peers_badge':
      case 'member_intro_badges':
      case 'member_intro_badge':
      case 'peers_introduced':
      case 'peer_introduced':
        final targetUserId =
            uri.queryParameters['user_id'] ??
            uri.queryParameters['userId'] ??
            uri.queryParameters['peer_id'] ??
            uri.queryParameters['peerId'];
        safePush(
          AppRoutes.badges,
          arguments: {
            'initialTabIndex': 1,
            if (targetUserId != null && targetUserId.trim().isNotEmpty)
              'userId': targetUserId.trim(),
          },
        );
        break;

      case 'badges':
      case 'badge':
      case 'my_badges':
      case 'my_badge':
      case 'badges_screen':
      case 'my_badges_screen':
      case 'milestones':
      case 'milestone':
      case 'coin_milestones':
      case 'coin_milestone':
      case 'recognition':
      case 'my_recognition':
      case 'view_my_achievement':
      case 'achievement':
      case 'achievements':
        final rawBadgeTab =
            (tab ??
                    uri.queryParameters['section'] ??
                    uri.queryParameters['category'] ??
                    uri.queryParameters['sub_tab'] ??
                    uri.queryParameters['subTab'] ??
                    cleanId ??
                    '')
                .toLowerCase()
                .replaceAll('-', '_')
                .trim();
        final isPeersIntroducedTab =
            rawBadgeTab == '1' ||
            rawBadgeTab.contains('growth') ||
            rawBadgeTab.contains('peer') ||
            rawBadgeTab.contains('intro') ||
            rawBadgeTab.contains('member');
        final targetUserId =
            uri.queryParameters['user_id'] ??
            uri.queryParameters['userId'] ??
            uri.queryParameters['peer_id'] ??
            uri.queryParameters['peerId'];
        safePush(
          AppRoutes.badges,
          arguments: {
            'initialTabIndex': isPeersIntroducedTab ? 1 : 0,
            if (targetUserId != null && targetUserId.trim().isNotEmpty)
              'userId': targetUserId.trim(),
          },
        );
        break;

      case 'coin_guidelines':
        safePush(AppRoutes.coinGuidelines);
        break;

      case 'impact_guidelines':
      case 'discover_the_impact_system':
      case 'discover_impact_system':
      case 'impact_system':
      case 'lsr':
      case 'lsr_goal':
      case 'set_my_lsr_goal':
      case 'explore_lsr':
        safePush(AppRoutes.impactGuidelines);
        break;

      // 11. P2P Meetings
      case 'p2p_meetings':
      case 'p2p_meeting':
      case 'p2p':
      case 'meetings':
        final initialTab = int.tryParse(tab ?? '') ?? 0;
        safePush(AppRoutes.p2pMeetings, arguments: initialTab);
        break;

      case 'add_p2p_meeting':
        safePush(AppRoutes.addP2pMeeting);
        break;

      // 12. Referrals
      case 'referrals':
      case 'referral':
      case 'view_referral':
        safePush(AppRoutes.referrals);
        break;

      case 'add_referral':
        safePush(AppRoutes.addReferral);
        break;

      // 13. Business Deals
      case 'business_deals':
      case 'business_deal':
      case 'deals':
        safePush(AppRoutes.businessDeals);
        break;

      case 'add_business_deal':
        safePush(AppRoutes.addBusinessDeal);
        break;

      // 14. Testimonials
      case 'testimonials':
      case 'testimonial':
        safePush(AppRoutes.testimonials);
        break;

      case 'add_testimonial':
        safePush(AppRoutes.addTestimonial);
        break;

      // 16. Highlights & Other Actions
      case 'recommend_peer':
      case 'introduce_peer':
      case 'introduce_a_peer':
        safePush(AppRoutes.recommendPeer);
        break;

      case 'top_community_builders':
      case 'top_builders':
      case 'introduced_peers':
        safePush(AppRoutes.topCommunityBuilders);
        break;

      case 'my_network':
      case 'invite_friends':
        safePush(AppRoutes.myNetwork);
        break;

      case 'gratitude_script':
      case 'recognise_a_peer':
      case 'recognize_a_peer':
      case 'recognise_peer':
      case 'recognize_peer':
        safePush(AppRoutes.gratitudeScript);
        break;

      case 'last_month_activity':
      case 'my_journey':
      case 'impact_recap':
      case 'view_my_journey':
      case 'peer_anniversary':
        safePush(AppRoutes.lastMonthActivity);
        break;

      case 'become_mentor':
        safePush(AppRoutes.becomeMentor);
        break;

      case 'become_speaker':
        safePush(AppRoutes.becomeSpeaker);
        break;

      case 'become_leader':
      case 'become_a_leader':
      case 'become_leaders':
      case 'become_leader_screen':
      case 'become_a_leader_screen':
      case 'explore_leadership':
      case 'explore_leadership_screen':
      case 'explore_leadership_roles':
      case 'explore_leadership_roles_screen':
      case 'leadership_role':
      case 'leadership_roles':
      case 'apply_leadership':
      case 'apply_leadership_leader':
      case 'apply_leader':
        final roleParam =
            uri.queryParameters['role'] ??
            uri.queryParameters['selected_role'] ??
            uri.queryParameters['selectedRole'];
        if (!isAuthenticated) {
          safePush(AppRoutes.login);
          return;
        }
        safePush(
          AppRoutes.leadershipRole,
          arguments: {
            if (roleParam != null && roleParam.isNotEmpty) 'role': roleParam,
          },
        );
        break;

      case 'start_a_circle':
      case 'start_a_circle_screen':
      case 'start_circle':
      case 'start_circle_screen':
      case 'begin_your_circle':
      case 'found_a_circle':
      case 'build_circle':
      case 'build_a_circle':
        safePush(AppRoutes.circles, arguments: {'initialTabIndex': 4});
        break;

      case 'apply_to_found_a_circle':
      case 'circle_founder':
        safePush(AppRoutes.leadershipRole, arguments: {'role': 'CF'});
        break;

      case 'apply_to_lead_cd':
      case 'apply_to_lead_circle_director':
      case 'circle_director':
        safePush(AppRoutes.leadershipRole, arguments: {'role': 'CD'});
        break;

      case 'apply_to_lead_id':
      case 'apply_to_lead_industry_director':
      case 'industry_director':
        safePush(AppRoutes.leadershipRole, arguments: {'role': 'ID'});
        break;

      case 'apply_to_lead_ed':
      case 'apply_to_lead_ded':
      case 'apply_to_lead_district_executive_director':
      case 'executive_director':
        safePush(AppRoutes.leadershipRole, arguments: {'role': 'DED'});
        break;

      case 'partner_with_us':
        safePush(AppRoutes.partnerWithUs);
        break;

      case 'membership':
      case 'membership_screen':
      case 'membership_paywall':
      case 'apply_membership':
      case 'apply_membership_screen':
      case 'aplly_membership_screen':
      case 'apply_for_membership':
      case 'begin_application':
        safePush(AppRoutes.membershipPaywall);
        break;

      case 'membership_login':
      case 'member_login':
        safePush(AppRoutes.login);
        break;

      case 'become_an_ambasador':
      case 'become_an_ambasador_screen':
      case 'become_an_ambassador':
      case 'become_an_ambassador_screen':
      case 'become_ambassador':
      case 'become_ambasador':
        safePush(AppRoutes.partnerWithUs);
        break;

      case 'meet_our_advisor':
      case 'meet_our_advisor_screen':
      case 'meet_advisor':
      case 'meet_advisors':
        safePush(AppRoutes.becomeMentor);
        break;

      case 'meeting_agenda':
      case 'meeting_agenda_screen':
      case 'agenda':
        safePush(AppRoutes.events);
        break;

      case 'all_citizes':
      case 'all_citizes_screen':
      case 'all_citizens':
      case 'all_citizens_screen':
        safePush(AppRoutes.peers);
        break;

      case 'register':
      case 'invite':
      case 'join':
        try {
          // 1. Check if user is currently logged in
          bool isAuthenticated = false;
          UserEntity? currentUser;
          try {
            if (!navContext.mounted) return;
            final authState = navContext.read<AuthBloc>().state;
            currentUser = authState.user;
            isAuthenticated =
                authState is AuthAuthenticated ||
                authState is AuthVerifySuccess ||
                currentUser != null;
          } catch (_) {}

          final token = await HiveCacheStore().get<String>(
            AppCacheBoxes.authBox,
            AppCacheKeys.authToken,
          );
          final hasToken = token != null && token.trim().isNotEmpty;

          if (!context.mounted) return;

          if (isAuthenticated || hasToken) {
            final target = (cleanId != null && cleanId.isNotEmpty)
                ? cleanId
                : ref;
            if (target != null && target.trim().isNotEmpty) {
              final trimmedTarget = target.trim();
              ProfileEntity? currentProfile;
              try {
                currentProfile = context.read<ProfileBloc>().state.profile;
              } catch (_) {}

              final currentUserId = currentProfile?.id ?? currentUser?.id;
              final currentRefCode = currentProfile?.referralCode?.trim();
              final dioClient = DioClient();

              // Direct check: If referral code or id belongs to the current user, open own profile
              if (trimmedTarget == currentUserId ||
                  (currentRefCode != null &&
                      currentRefCode.isNotEmpty &&
                      trimmedTarget.toLowerCase() ==
                          currentRefCode.toLowerCase())) {
                debugPrint(
                  '[DeepLinkService] Current user scanned/opened own referral link -> opening ProfileScreen',
                );
                safePush(AppRoutes.profile);
                return;
              }

              // Validate referral code to resolve to peer ID and verify ownership
              String resolvedPeerId = trimmedTarget;
              try {
                final res = await dioClient.dio.get(
                  ApiEndpoints.validateReferralCode(trimmedTarget),
                );
                final resData = res.data;
                final map = resData is Map<String, dynamic>
                    ? (resData['data'] is Map<String, dynamic>
                          ? resData['data'] as Map<String, dynamic>
                          : resData)
                    : null;
                if (map != null) {
                  final refModel = ReferralValidationModel.fromJson(map);
                  final referrerId = refModel.referrer?.id;
                  if (referrerId != null && referrerId.isNotEmpty) {
                    if (referrerId == currentUserId) {
                      debugPrint(
                        '[DeepLinkService] Validated referral belongs to current user -> opening ProfileScreen',
                      );
                      safePush(AppRoutes.profile);
                      return;
                    }
                    resolvedPeerId = referrerId;
                  }
                }
              } catch (e) {
                debugPrint(
                  '[DeepLinkService] Referral code validation check error: $e',
                );
              }

              debugPrint(
                '[DeepLinkService] Navigating to peer profile: $resolvedPeerId',
              );
              safePush(AppRoutes.peerProfile, arguments: resolvedPeerId);
              return;
            }
            debugPrint(
              '[DeepLinkService] User is already signed in; no inviter peer id found in invite link.',
            );
            safePush(AppRoutes.peers);
            return;
          }
        } catch (e) {
          debugPrint('[DeepLinkService] Error handling invite link: $e');
        }
        if (!isAuthenticated) {
          routeToRegister(referralCode: ref);
        } else {
          safePush(AppRoutes.peers);
        }
        break;

      default:
        final fallbackMatchedCircle =
            matchDirectCircleName(circleCandidate) ??
            matchDirectCircleName(type) ??
            matchDirectCircleName(cleanType);
        if (fallbackMatchedCircle != null) {
          debugPrint(
            '[DeepLinkService] 🎯 Fallback circle deep link detected: $fallbackMatchedCircle',
          );
          safePush(
            AppRoutes.circles,
            arguments: {
              'initialTabIndex': 1,
              'highlightCircleName': fallbackMatchedCircle,
            },
          );
        } else {
          debugPrint('[DeepLinkService] Unhandled deep link type: $type');
          final fallbackNav =
              navigatorKey.currentState ??
              (navContext.mounted ? Navigator.of(navContext) : null);
          if (fallbackNav != null && fallbackNav.canPop()) {
            fallbackNav.popUntil((route) => route.isFirst);
          } else {
            safePush(AppRoutes.home);
          }
        }
        break;
    }
  }

  /// Public handler for content scanned from QR code or barcode inside the app
  Future<void> handleScannedContent(
    String rawContent,
    BuildContext context,
  ) async {
    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) return;

    debugPrint('[DeepLinkService] handleScannedContent: $trimmed');

    // A business card: a Peers card link or a vCard QR. It opens a preview
    // where the member chooses to save it.
    if (CardLink.slugFrom(trimmed) != null || CardVCard.looksLike(trimmed)) {
      final nav = navigatorKey.currentState ??
          (context.mounted ? Navigator.of(context) : null);
      nav?.pushNamed(AppRoutes.scanCardPreview, arguments: trimmed);
      return;
    }

    // 1. Normalize candidates
    String candidate = trimmed;
    final lowerCandidate = candidate.toLowerCase();
    if (!candidate.contains('://') &&
        (lowerCandidate.startsWith('http') ||
            lowerCandidate.startsWith('peersglobal.com') ||
            lowerCandidate.startsWith('unity.peersglobal.com') ||
            lowerCandidate.startsWith('devunity.peersglobal.com') ||
            lowerCandidate.startsWith('peersunity.com') ||
            lowerCandidate.startsWith('dev.peersunity.com') ||
            lowerCandidate.startsWith('www.') ||
            candidate.contains('/'))) {
      candidate = 'https://$candidate';
    }

    // 2. Extract code / id if it's a URL
    String targetIdOrCode = trimmed;
    final uri = Uri.tryParse(candidate);
    if (uri != null) {
      final refParam =
          uri.queryParameters['ref'] ??
          uri.queryParameters['code'] ??
          uri.queryParameters['id'] ??
          uri.queryParameters['peer_id'] ??
          uri.queryParameters['member_id'];
      if (refParam != null && refParam.trim().isNotEmpty) {
        targetIdOrCode = refParam.trim();
      } else {
        final segments = normalizeDeepLinkSegments(uri);
        if (segments.isNotEmpty) {
          final last = segments.last.trim();
          final first = segments.first.trim().toLowerCase();
          if (segments.length > 1 &&
              (first == 'register' ||
                  first == 'invite' ||
                  first == 'join' ||
                  first == 'peer' ||
                  first == 'profile')) {
            targetIdOrCode = segments[1].trim();
          } else if (last.isNotEmpty &&
              last != 'app' &&
              last != 'register' &&
              last != 'invite' &&
              last != 'join') {
            targetIdOrCode = last;
          }
        }
      }
    }

    final nav =
        navigatorKey.currentState ??
        (context.mounted ? Navigator.of(context) : null);

    // 3. Check if target belongs to the current user
    try {
      final navContext = navigatorKey.currentContext ?? context;
      ProfileEntity? currentProfile;
      try {
        currentProfile = navContext.read<ProfileBloc>().state.profile;
      } catch (_) {}

      final currentUserId =
          currentProfile?.id ?? navContext.read<AuthBloc>().state.user?.id;
      final currentRefCode = currentProfile?.referralCode?.trim();

      if (targetIdOrCode == currentUserId ||
          (currentRefCode != null &&
              currentRefCode.isNotEmpty &&
              targetIdOrCode.toLowerCase() == currentRefCode.toLowerCase())) {
        debugPrint(
          '[DeepLinkService] In-app scan belongs to current user -> opening ProfileScreen',
        );
        nav?.pushNamed(AppRoutes.profile);
        return;
      }

      // 4. Validate referral code to resolve to peer ID if necessary
      String resolvedPeerId = targetIdOrCode;
      try {
        final dioClient = DioClient();
        final res = await dioClient.dio.get(
          ApiEndpoints.validateReferralCode(targetIdOrCode),
        );
        final resData = res.data;
        final map = resData is Map<String, dynamic>
            ? (resData['data'] is Map<String, dynamic>
                  ? resData['data'] as Map<String, dynamic>
                  : resData)
            : null;
        if (map != null) {
          final refModel = ReferralValidationModel.fromJson(map);
          final referrerId = refModel.referrer?.id;
          if (referrerId != null && referrerId.isNotEmpty) {
            if (referrerId == currentUserId) {
              nav?.pushNamed(AppRoutes.profile);
              return;
            }
            resolvedPeerId = referrerId;
          }
        }
      } catch (_) {}

      debugPrint(
        '[DeepLinkService] In-app scan -> opening PeerProfile: $resolvedPeerId',
      );
      nav?.pushNamed(AppRoutes.peerProfile, arguments: resolvedPeerId);
    } catch (e) {
      debugPrint('[DeepLinkService] In-app scan dispatch error: $e');
      nav?.pushNamed(AppRoutes.peerProfile, arguments: targetIdOrCode);
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
