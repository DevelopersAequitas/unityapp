import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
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
import 'package:unity/services/post_service.dart';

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
      if (type == 'edit_profile' || type == 'editprofile') {
        final section = int.tryParse(uri.queryParameters['section'] ?? '');
        _navigateToEditProfile(initialSection: section);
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

    // 1. Custom Scheme: peersunity:// or greenpreneur://
    if (uri.scheme == currentScheme) {
      String? profileId;
      String? refCode;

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
    }
    // 2. Universal Link: https://peersunity.com/ or https://greenpreneur.in/
    else if (uri.host.contains(currentDomain)) {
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
    }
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
        if (navigator.context.mounted) {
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
