import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/main.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/features/requirements/presentation/screens/requirement_detail_screen.dart';
import 'package:unity/features/post_detail/presentation/screens/post_detail_screen.dart';
import 'package:unity/features/peers/presentation/screens/event_pass_screen.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/services/maintenance_service.dart';

/// DeepLinkService - Manages incoming app links and custom scheme redirection.
///
/// This service intercepts and routes deep links from:
/// - Custom Schemes: `peersunity://` or `greenpreneur://`
/// - Universal HTTPS Links: `https://peersunity.com/` or `https://dev.peersunity.com/`
///
/// ### Core Router Endpoint: `/share`
/// Both mobile apps use a unified routing endpoint: `/share` (which hits a generic PHP redirector page).
/// E.g. `https://peersunity.com/share?type=post&id=UUID`
///
/// ### How to add a new deep link type:
/// 1. **Do NOT update the PHP backend redirector code**. The backend PHP script is generic and
///    forwards all query parameters (`type` and `id`) to the app custom scheme automatically.
/// 2. **In this file (`deep_link_service.dart`)**:
///    - Locate the `_handleUri` method.
///    - Under the `// 0. Universal/Scheme Share Link` block, append your new type handler:
///      ```dart
///      else if (type == 'my_new_type') {
///        _navigateToMyNewScreen(cleanId);
///        return;
///      }
///      ```
///    - Implement the navigation/fetch method (`_navigateToMyNewScreen`) below.
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  void init() {
    _appLinks = AppLinks();

    // 1. Handle links when app is already running (foreground/background)
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      _handleUri(uri);
    });

    // 2. Handle links that opened the app from a terminated state
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) {
        _handleUri(uri);
      }
    });
  }

  void _handleUri(Uri uri) {
    if (MaintenanceService.instance.maintenanceNotifier.value.isActive ||
        MaintenanceService.enableMockActive) {
      debugPrint(
        '[DeepLink] Maintenance is currently active. Suppressing deep link: $uri',
      );
      return;
    }

    debugPrint('[DeepLink] Handling URI: $uri');
    debugPrint(
      '[DeepLink] Scheme: ${uri.scheme}, Host: ${uri.host}, Path: ${uri.path}, Query: ${uri.queryParameters}',
    );

    final currentScheme = AppEnvironment.appScheme;
    final currentDomain = AppEnvironment.appDomain;

    // 0. Universal/Scheme Share Link: https://<domain>/share?type=XXX&id=YYY
    if (uri.path.contains('/share') || uri.host == 'share') {
      final type = uri.queryParameters['type'];
      final id = uri.queryParameters['id'];
      if (type == 'create_post' ||
          type == 'createpost' ||
          type == 'create-post' ||
          type == 'add_post' ||
          type == 'add-post' ||
          type == 'addpost') {
        _navigateToCreatePost();
        return;
      }
      if (type == 'edit_profile' || type == 'editprofile') {
        final section = int.tryParse(uri.queryParameters['section'] ?? '');
        _navigateToEditProfile(initialSection: section);
        return;
      }
      if (type == 'referral' ||
          type == 'referrals' ||
          type == 'give_referral' ||
          type == 'givereferral' ||
          type == 'give-referral' ||
          type == 'submit_referral' ||
          type == 'submitreferral' ||
          type == 'submit-referral') {
        _navigateToReferrals();
        return;
      }
      if (type == 'join_circle' ||
          type == 'joincircle' ||
          type == 'join-circle' ||
          type == 'join_chapter' ||
          type == 'joinchapter' ||
          type == 'join-chapter') {
        _navigateToCircles(subTab: 1);
        return;
      }
      if (type == 'circle' ||
          type == 'circles' ||
          type == 'chapter' ||
          type == 'chapters') {
        final subTab = int.tryParse(
              uri.queryParameters['subtab'] ?? uri.queryParameters['tab'] ?? '',
            ) ??
            ((uri.queryParameters['subtab'] == 'join' ||
                    uri.queryParameters['tab'] == 'join')
                ? 1
                : 1);
        _navigateToCircles(subTab: subTab);
        return;
      }
      if (type == 'event_qr' ||
          type == 'event_pass' ||
          type == 'event_ticket' ||
          type == 'eventqr' ||
          type == 'eventpass' ||
          type == 'qr_pass' ||
          type == 'qrpass' ||
          type == 'event') {
        final cleanId = (id ??
                uri.queryParameters['event_id'] ??
                uri.queryParameters['occurrence_id'] ??
                uri.queryParameters['registration_id'] ??
                '')
            .replaceAll('/', '')
            .trim();
        final occurrenceId = uri.queryParameters['occurrence_id'];
        final registrationId = uri.queryParameters['registration_id'];
        _navigateToEventPass(
          id: cleanId,
          occurrenceId: occurrenceId,
          registrationId: registrationId,
        );
        return;
      }
      if (type != null && id != null && id.isNotEmpty) {
        final cleanId = id.replaceAll('/', '').trim();
        if (type == 'post') {
          _navigateToPost(cleanId);
          return;
        } else if (type == 'profile' || type == 'digital_card') {
          _navigateToProfile(cleanId);
          return;
        } else if (type == 'requirement') {
          _navigateToRequirement(cleanId);
          return;
        }
      }
    }

    // 1. Custom Scheme: peersunity:// or greenpreneur:// or fempreneur://
    if (uri.scheme == currentScheme) {
      String? profileId;
      String? refCode;

      // Handle create post: scheme://create_post or scheme://create-post or scheme://add_post
      if (uri.host == 'create_post' ||
          uri.host == 'createpost' ||
          uri.host == 'create-post' ||
          uri.host == 'add_post' ||
          uri.host == 'add-post' ||
          uri.host == 'addpost' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'create_post' ||
                  uri.pathSegments.first == 'createpost' ||
                  uri.pathSegments.first == 'create-post' ||
                  uri.pathSegments.first == 'add_post' ||
                  uri.pathSegments.first == 'add-post' ||
                  uri.pathSegments.first == 'addpost'))) {
        _navigateToCreatePost();
        return;
      }

      // Handle referrals: scheme://referrals or scheme://referral or scheme://give_referral
      if (uri.host == 'referral' ||
          uri.host == 'referrals' ||
          uri.host == 'give_referral' ||
          uri.host == 'givereferral' ||
          uri.host == 'give-referral' ||
          uri.host == 'submit_referral' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'referral' ||
                  uri.pathSegments.first == 'referrals' ||
                  uri.pathSegments.first == 'give_referral' ||
                  uri.pathSegments.first == 'givereferral' ||
                  uri.pathSegments.first == 'give-referral' ||
                  uri.pathSegments.first == 'submit_referral'))) {
        _navigateToReferrals();
        return;
      }

      // Handle join circle: scheme://join_circle or scheme://join-circle or scheme://join_chapter
      if (uri.host == 'join_circle' ||
          uri.host == 'joincircle' ||
          uri.host == 'join-circle' ||
          uri.host == 'join_chapter' ||
          uri.host == 'joinchapter' ||
          uri.host == 'join-chapter' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'join_circle' ||
                  uri.pathSegments.first == 'joincircle' ||
                  uri.pathSegments.first == 'join-circle' ||
                  uri.pathSegments.first == 'join_chapter' ||
                  uri.pathSegments.first == 'joinchapter'))) {
        _navigateToCircles(subTab: 1);
        return;
      }

      // Handle circle tab: scheme://circles?subtab=1 or scheme://circle?subtab=1
      if (uri.host == 'circle' ||
          uri.host == 'circles' ||
          uri.host == 'chapter' ||
          uri.host == 'chapters' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'circle' ||
                  uri.pathSegments.first == 'circles' ||
                  uri.pathSegments.first == 'chapter' ||
                  uri.pathSegments.first == 'chapters'))) {
        final subTab = int.tryParse(
              uri.queryParameters['subtab'] ?? uri.queryParameters['tab'] ?? '',
            ) ??
            ((uri.queryParameters['subtab'] == 'join' ||
                    uri.queryParameters['tab'] == 'join')
                ? 1
                : 1);
        _navigateToCircles(subTab: subTab);
        return;
      }

      // Handle profile: scheme://profile/USER_ID or scheme:///profile/USER_ID
      if (uri.host == 'profile') {
        profileId = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      } else if (uri.pathSegments.isNotEmpty &&
          uri.pathSegments.first == 'profile') {
        profileId = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
      }

      // Fallback: check query parameters for ?profile=ID or ?id=ID
      profileId ??= uri.queryParameters['profile'] ?? uri.queryParameters['id'];

      if (profileId != null && profileId.isNotEmpty) {
        // Sanitize profileId (remove trailing slashes or spaces)
        profileId = profileId.replaceAll('/', '').trim();
        _navigateToProfile(profileId);
        return;
      }

      // Handle registration: scheme://register?ref=CODE
      refCode =
          uri.queryParameters['ref'] ??
          (uri.host == 'register'
               ? (uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null)
               : null);
      if (refCode != null && refCode.isNotEmpty) {
        _navigateToRegistration(refCode);
        return;
      }

      // Handle requirement: scheme://requirement/ID
      String? requirementId;
      if (uri.host == 'requirement') {
        requirementId = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.first
            : null;
      } else if (uri.pathSegments.isNotEmpty &&
          uri.pathSegments.first == 'requirement') {
        requirementId = uri.pathSegments.length > 1
            ? uri.pathSegments[1]
            : null;
      }
      requirementId ??=
          uri.queryParameters['requirement'] ??
          uri.queryParameters['requirementId'];

      if (requirementId != null && requirementId.isNotEmpty) {
        requirementId = requirementId.replaceAll('/', '').trim();
        _navigateToRequirement(requirementId);
        return;
      }

      // Handle edit profile: scheme://edit_profile or scheme://editprofile
      if (uri.host == 'edit_profile' ||
          uri.host == 'editprofile' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'edit_profile' ||
                  uri.pathSegments.first == 'editprofile'))) {
        final section = int.tryParse(uri.queryParameters['section'] ?? '');
        _navigateToEditProfile(initialSection: section);
        return;
      }

      // Handle event pass / QR: scheme://event_pass?id=ID or scheme://event_qr?id=ID or scheme://event/ID/pass or scheme://event/ID/qr
      if (uri.host == 'event_pass' ||
          uri.host == 'eventpass' ||
          uri.host == 'event_qr' ||
          uri.host == 'eventqr' ||
          uri.host == 'event_ticket' ||
          uri.host == 'event' ||
          uri.host == 'events' ||
          (uri.pathSegments.isNotEmpty &&
              (uri.pathSegments.first == 'event_pass' ||
                  uri.pathSegments.first == 'eventpass' ||
                  uri.pathSegments.first == 'event_qr' ||
                  uri.pathSegments.first == 'eventqr' ||
                  uri.pathSegments.first == 'events' ||
                  uri.pathSegments.first == 'event'))) {
        String? eventId = uri.queryParameters['id'] ??
            uri.queryParameters['event_id'] ??
            uri.queryParameters['eventId'];
        if (eventId == null || eventId.isEmpty) {
          if (uri.pathSegments.isNotEmpty) {
            if (uri.pathSegments.first == 'event' ||
                uri.pathSegments.first == 'events' ||
                uri.pathSegments.first == 'event_pass' ||
                uri.pathSegments.first == 'event_qr') {
              eventId = uri.pathSegments.length > 1
                  ? uri.pathSegments[1]
                  : (uri.host != 'event' && uri.host != 'events'
                      ? uri.pathSegments.first
                      : null);
            } else {
              eventId = uri.pathSegments.first;
            }
          }
        }
        eventId ??= uri.queryParameters['occurrence_id'] ??
            uri.queryParameters['registration_id'];

        if (eventId != null && eventId.isNotEmpty) {
          eventId = eventId.replaceAll('/', '').trim();
          _navigateToEventPass(
            id: eventId,
            occurrenceId: uri.queryParameters['occurrence_id'],
            registrationId: uri.queryParameters['registration_id'],
          );
          return;
        }
      }
    }
    // 2. Universal Link: https://peersunity.com/ or https://greenpreneur.in/
    else if (uri.host.contains(currentDomain)) {
      // Create Post: https://domain/create_post or https://domain/create-post
      if (uri.path.contains('create_post') ||
          uri.path.contains('createpost') ||
          uri.path.contains('create-post') ||
          uri.path.contains('add_post') ||
          uri.path.contains('add-post') ||
          uri.path.contains('addpost') ||
          uri.queryParameters['type'] == 'create_post' ||
          uri.queryParameters['type'] == 'createpost' ||
          uri.queryParameters['type'] == 'create-post' ||
          uri.queryParameters['type'] == 'add_post' ||
          uri.queryParameters['type'] == 'add-post' ||
          uri.queryParameters['type'] == 'addpost') {
        _navigateToCreatePost();
        return;
      }

      // Referrals Screen: https://domain/referrals or https://domain/referral
      if (uri.path.contains('referrals') ||
          uri.path.contains('referral') ||
          uri.queryParameters['type'] == 'referral' ||
          uri.queryParameters['type'] == 'referrals' ||
          uri.queryParameters['type'] == 'give_referral' ||
          uri.queryParameters['type'] == 'submit_referral') {
        _navigateToReferrals();
        return;
      }

      // Join Circle: https://domain/join_circle or https://domain/join-circle
      if (uri.path.contains('join_circle') ||
          uri.path.contains('joincircle') ||
          uri.path.contains('join-circle') ||
          uri.path.contains('join_chapter') ||
          uri.path.contains('joinchapter') ||
          uri.queryParameters['type'] == 'join_circle' ||
          uri.queryParameters['type'] == 'joincircle' ||
          uri.queryParameters['type'] == 'join_chapter' ||
          uri.queryParameters['type'] == 'joinchapter') {
        _navigateToCircles(subTab: 1);
        return;
      }

      // Circles: https://domain/circles or https://domain/circle
      if (uri.path.contains('circles') ||
          uri.path.contains('circle') ||
          uri.queryParameters['type'] == 'circle' ||
          uri.queryParameters['type'] == 'circles') {
        final subTab = int.tryParse(
              uri.queryParameters['subtab'] ?? uri.queryParameters['tab'] ?? '',
            ) ??
            ((uri.queryParameters['subtab'] == 'join' ||
                    uri.queryParameters['tab'] == 'join')
                ? 1
                : 1);
        _navigateToCircles(subTab: subTab);
        return;
      }

      // Registration: https://domain/register?ref=CODE
      if (uri.path.contains('register') ||
          uri.queryParameters.containsKey('ref')) {
        final refCode = uri.queryParameters['ref'];
        if (refCode != null && refCode.isNotEmpty) {
          _navigateToRegistration(refCode);
          return;
        }
      }

      // Edit Profile: https://peersunity.com/edit_profile or https://peersunity.com/share?type=edit_profile
      if (uri.path.contains('edit_profile') ||
          uri.path.contains('editprofile') ||
          uri.queryParameters['type'] == 'edit_profile' ||
          uri.queryParameters['type'] == 'editprofile') {
        final section = int.tryParse(uri.queryParameters['section'] ?? '');
        _navigateToEditProfile(initialSection: section);
        return;
      }

      // Profile: https://peersunity.com/profile/ID or https://peersunity.com/?profile=ID
      if (uri.path.contains('profile') ||
          uri.queryParameters.containsKey('profile') ||
          uri.queryParameters.containsKey('id')) {
        String? profileId =
            uri.queryParameters['profile'] ?? uri.queryParameters['id'];

        // Fallback to path segment if not in query params
        if (profileId == null || profileId.isEmpty) {
          if (uri.pathSegments.length >= 2 &&
              uri.pathSegments[0] == 'profile') {
            profileId = uri.pathSegments[1];
          } else if (uri.pathSegments.isNotEmpty) {
            // Check if first segment is the ID (e.g., peersunity.com/123)
            // But only if it's not a known route
            final first = uri.pathSegments.first;
            if (first != 'profile' && first != 'register') {
              profileId = first;
            }
          }
        }

        if (profileId != null && profileId.isNotEmpty) {
          profileId = profileId.replaceAll('/', '').trim();
          _navigateToProfile(profileId);
          return;
        }
      }

      // Requirement: https://peersunity.com/requirement/ID or https://peersunity.com/requirement?id=ID
      if (uri.path.contains('requirement') ||
          uri.queryParameters.containsKey('requirement') ||
          uri.queryParameters.containsKey('id')) {
        String? requirementId =
            uri.queryParameters['requirement'] ?? uri.queryParameters['id'];

        if (requirementId == null || requirementId.isEmpty) {
          if (uri.pathSegments.length >= 2 &&
              uri.pathSegments[0] == 'requirement') {
            requirementId = uri.pathSegments[1];
          }
        }

        // Only navigate if we actually have an ID and it's likely a requirement link
        // (to avoid accidental navigation from home or other pages)
        if (requirementId != null &&
            requirementId.isNotEmpty &&
            (uri.path.contains('requirement') ||
                uri.host.contains('requirement'))) {
          requirementId = requirementId.replaceAll('/', '').trim();
          _navigateToRequirement(requirementId);
          return;
        }
      }

      // Event Pass / QR: https://domain/share?type=event_qr&id=ID, https://domain/events/ID/pass, https://domain/event_pass?id=ID, etc.
      if (uri.path.contains('event_pass') ||
          uri.path.contains('eventpass') ||
          uri.path.contains('event_qr') ||
          uri.path.contains('eventqr') ||
          (uri.path.contains('events') &&
              (uri.path.contains('pass') || uri.path.contains('qr'))) ||
          uri.queryParameters['type'] == 'event_qr' ||
          uri.queryParameters['type'] == 'event_pass' ||
          uri.queryParameters['type'] == 'event_ticket') {
        String? eventId = uri.queryParameters['id'] ??
            uri.queryParameters['event_id'] ??
            uri.queryParameters['eventId'];

        if (eventId == null || eventId.isEmpty) {
          if (uri.pathSegments.length >= 2 &&
              (uri.pathSegments[0] == 'events' ||
                  uri.pathSegments[0] == 'event')) {
            eventId = uri.pathSegments[1];
          } else if (uri.pathSegments.isNotEmpty) {
            final first = uri.pathSegments.first;
            if (first != 'events' &&
                first != 'event' &&
                first != 'event_pass' &&
                first != 'event_qr') {
              eventId = first;
            }
          }
        }
        eventId ??= uri.queryParameters['occurrence_id'] ??
            uri.queryParameters['registration_id'];

        if (eventId != null && eventId.isNotEmpty) {
          eventId = eventId.replaceAll('/', '').trim();
          _navigateToEventPass(
            id: eventId,
            occurrenceId: uri.queryParameters['occurrence_id'],
            registrationId: uri.queryParameters['registration_id'],
          );
          return;
        }
      }
    }
  }

  void _navigateToCreatePost() {
    debugPrint('[DeepLink] Navigating to create post screen');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot navigate to create post');
        return;
      }

      navigator.push(
        MaterialPageRoute(
          builder: (context) => const CreatePostScreen(),
        ),
      );
    });
  }

  void _navigateToReferrals() {
    debugPrint('[DeepLink] Navigating to referrals screen');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint(
          '[DeepLink] User is not logged in, cannot navigate to referrals',
        );
        return;
      }

      navigator.push(
        MaterialPageRoute(
          builder: (context) => const ReferralsScreen(),
        ),
      );
    });
  }

  void _navigateToRegistration(String refCode) {
    debugPrint('[DeepLink] Navigating to registration with code: $refCode');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token != null && token.isNotEmpty) {
        debugPrint(
          '[DeepLink] User is already logged in, ignoring registration link',
        );
        return;
      }

      navigator.push(
        MaterialPageRoute(
          builder: (context) => RegisterScreen(referralCode: refCode),
        ),
      );
    });
  }

  void _navigateToProfile(String profileId) {
    debugPrint('[DeepLink] Navigating to profile: $profileId');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot view profile');
        return;
      }

      final currentUserId = await authStorage.getUserId();
      if (currentUserId != null && profileId == currentUserId) {
        navigator.push(
          MaterialPageRoute(
            builder: (context) => const ProfileScreen(isOwnProfile: true),
          ),
        );
        return;
      }

      navigator.push(
        MaterialPageRoute(
          builder: (context) => MemberProfileScreen(memberId: profileId),
        ),
      );
    });
  }

  void _navigateToRequirement(String requirementId) {
    debugPrint('[DeepLink] Navigating to requirement: $requirementId');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot view requirement');
        return;
      }

      await AccessControlService.refreshFromServerIfPossible();
      if (AccessControlService.isFreePeer) {
        if (navigator.mounted) {
          await showSubscriptionBottomSheet(navigator.context);
        }
        return;
      }

      navigator.push(
        MaterialPageRoute(
          builder: (context) => RequirementDetailScreen(
            requirementId: requirementId,
            requirement: null,
          ),
        ),
      );
    });
  }

  void _navigateToPost(String postId) {
    debugPrint('[DeepLink] Navigating to post: $postId');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot view post');
        return;
      }

      if (!navigator.mounted) return;

      // Show temporary loading indicator
      showDialog(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Fetch the post details from the API
      final postService = PostService();
      final result = await postService.fetchPostById(postId);

      // Dismiss loading dialog
      if (navigator.mounted) {
        Navigator.pop(navigator.context);
      }

      if (result['success'] == true && result['post'] != null) {
        final post = result['post'] as PostModel;
        navigator.push(
          MaterialPageRoute(
            builder: (context) => PostDetailScreen(
              post: post,
            ),
          ),
        );
      } else {
        debugPrint('[DeepLink] Failed to load post: ${result['message']}');
        if (navigator.mounted) {
          ScaffoldMessenger.of(navigator.context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to load post'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _navigateToEditProfile({int? initialSection}) {
    debugPrint('[DeepLink] Navigating to edit profile');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot edit profile');
        return;
      }

      if (!navigator.mounted) return;

      // Show temporary loading indicator
      showDialog(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      try {
        final dataSource = ProfileRemoteDataSourceImpl();
        final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);
        final profileEntity = await repository.getProfile();
        final userProfile = UserProfile.fromEntity(profileEntity);

        // Dismiss loading dialog
        if (navigator.mounted) {
          Navigator.pop(navigator.context);
        }

        if (navigator.mounted) {
          navigator.push(
            MaterialPageRoute(
              builder: (context) => EditProfileScreen(
                profile: userProfile,
                initialSection: initialSection,
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('[DeepLink] Failed to load profile for editing: $e');
        if (navigator.mounted) {
          Navigator.pop(navigator.context);
          ScaffoldMessenger.of(navigator.context).showSnackBar(
            SnackBar(
              content: Text('Failed to open Edit Profile: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _navigateToCircles({int subTab = 1}) {
    debugPrint('[DeepLink] Navigating to circles tab (subTab: $subTab)');

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot view circles');
        return;
      }

      if (!navigator.mounted) return;

      // Pop back to root if there are other screens pushed on top
      navigator.popUntil((route) => route.isFirst);

      // Switch tab using AppNavigationService (Tab 3: Circles, subTab 1: Join a Circle)
      AppNavigationService.instance.switchTab(3, circlesSubTab: subTab);
    });
  }

  void _navigateToEventPass({
    required String id,
    String? occurrenceId,
    String? registrationId,
  }) {
    debugPrint(
      '[DeepLink] Navigating to event pass: id=$id, occurrenceId=$occurrenceId, registrationId=$registrationId',
    );

    _waitForNavigatorAndNavigate((navigator) async {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('[DeepLink] User is not logged in, cannot view event pass');
        return;
      }

      if (!navigator.mounted) return;

      // Show temporary loading indicator
      showDialog(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      try {
        final eventService = EventService();

        // 1. First fetch events list to find the matching event
        EventModel? matchedEvent;
        final eventsResult = await eventService.fetchEvents(perPage: 100);

        if (eventsResult['success'] == true &&
            eventsResult['events'] is List<EventModel>) {
          final List<EventModel> events = eventsResult['events'];

          // 1a. Check registrationId match
          if (registrationId != null && registrationId.isNotEmpty) {
            try {
              matchedEvent = events.firstWhere(
                (e) => e.userRegistration?.registrationId == registrationId,
              );
            } catch (_) {}
          }

          // 1b. Check occurrenceId match
          if (matchedEvent == null &&
              occurrenceId != null &&
              occurrenceId.isNotEmpty) {
            try {
              matchedEvent =
                  events.firstWhere((e) => e.occurrenceId == occurrenceId);
            } catch (_) {}
          }

          // 1c. Check id match (could be event_id, occurrence_id, or registration_id)
          if (matchedEvent == null && id.isNotEmpty) {
            try {
              matchedEvent = events.firstWhere(
                (e) =>
                    e.eventId == id ||
                    e.occurrenceId == id ||
                    e.userRegistration?.registrationId == id,
              );
            } catch (_) {}
          }
        }

        // 2. If not found in live/upcoming events, check user's registered events
        if (matchedEvent == null) {
          final myRegsResult = await eventService.fetchMyRegistrations();
          if (myRegsResult['success'] == true &&
              myRegsResult['data'] != null) {
            final data = myRegsResult['data'] as Map<String, dynamic>;
            final items = data['items'] as List<dynamic>? ?? [];

            Map<String, dynamic>? regItem;
            // Match by registration_id
            if (registrationId != null && registrationId.isNotEmpty) {
              regItem = items.firstWhere(
                (it) =>
                    it is Map<String, dynamic> &&
                    it['registration_id']?.toString() == registrationId,
                orElse: () => null,
              ) as Map<String, dynamic>?;
            }

            // Match by occurrence_id
            if (regItem == null &&
                occurrenceId != null &&
                occurrenceId.isNotEmpty) {
              regItem = items.firstWhere(
                (it) =>
                    it is Map<String, dynamic> &&
                    it['occurrence_id']?.toString() == occurrenceId,
                orElse: () => null,
              ) as Map<String, dynamic>?;
            }

            // Match by id
            if (regItem == null && id.isNotEmpty) {
              regItem = items.firstWhere(
                (it) =>
                    it is Map<String, dynamic> &&
                    (it['event_id']?.toString() == id ||
                        it['occurrence_id']?.toString() == id ||
                        it['registration_id']?.toString() == id),
                orElse: () => null,
              ) as Map<String, dynamic>?;
            }

            if (regItem != null) {
              matchedEvent = EventModel.fromJson(regItem);
            }
          }
        }

        // 3. Fallback: construct an EventModel with available IDs so EventPassScreen can fetch details
        matchedEvent ??= EventModel(
          occurrenceId: occurrenceId ?? id,
          eventId: id,
          title: 'Event Pass',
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
          userRegistration: (registrationId != null || id.isNotEmpty)
              ? UserRegistrationInfo(
                  isRegistered: true,
                  registrationId: registrationId ?? id,
                  status: 'approved',
                  paymentStatus: 'paid',
                )
              : null,
        );

        // Dismiss loading dialog
        if (navigator.mounted) {
          Navigator.pop(navigator.context);
        }

        if (navigator.mounted) {
          navigator.push(
            MaterialPageRoute(
              builder: (context) => EventPassScreen(event: matchedEvent!),
            ),
          );
        }
      } catch (e) {
        debugPrint('[DeepLink] Failed to load event pass: $e');
        if (navigator.mounted) {
          Navigator.pop(navigator.context);
          ScaffoldMessenger.of(navigator.context).showSnackBar(
            SnackBar(
              content: Text('Failed to open event pass: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _waitForNavigatorAndNavigate(Function(NavigatorState) onNavigate) {
    if (rootNavigatorKey.currentState != null) {
      onNavigate(rootNavigatorKey.currentState!);
      return;
    }

    // If navigator is not ready (e.g. app launched from terminated state), wait for it
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (rootNavigatorKey.currentState != null) {
        timer.cancel();
        onNavigate(rootNavigatorKey.currentState!);
      }
    });
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
