import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:unity/main.dart';
import 'package:unity/screen/register_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/member_profile_screen.dart';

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
    
    if (uri.scheme == 'peersunity') {
      // Profile Link: peersunity://profile/USER_ID
      if (uri.host == 'profile') {
        final profileId = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
        if (profileId != null && profileId.isNotEmpty) {
          _navigateToProfile(profileId);
          return;
        }
      }
      
      // Custom Scheme: peersunity://register?ref=CODE
      final refCode = uri.queryParameters['ref'];
      if (refCode != null && refCode.isNotEmpty) {
        _navigateToRegistration(refCode);
      }
    }
    // Universal Link: https://peersunity.com/register?ref=CODE or https://peersunity.com/?profile=ID
    else if (uri.host.contains('peersunity.com')) {
      if (uri.path.contains('register') || uri.queryParameters.containsKey('ref')) {
        final refCode = uri.queryParameters['ref'];
        if (refCode != null && refCode.isNotEmpty) {
          _navigateToRegistration(refCode);
        }
      } else if (uri.path.contains('profile') || uri.queryParameters.containsKey('profile')) {
        String? profileId = uri.queryParameters['profile'];
        
        // Fallback to path segment if not in query params
        if (profileId == null || profileId.isEmpty) {
          profileId = uri.pathSegments.isNotEmpty && uri.pathSegments.length > 1 
              ? uri.pathSegments[1] 
              : (uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null);
        }

        if (profileId != null && profileId.isNotEmpty) {
          _navigateToProfile(profileId);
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
        debugPrint('[DeepLink] User is already logged in, ignoring registration link');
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

      navigator.push(
        MaterialPageRoute(
          builder: (context) => MemberProfileScreen(memberId: profileId),
        ),
      );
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
