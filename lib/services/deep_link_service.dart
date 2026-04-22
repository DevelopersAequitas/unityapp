import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:unity/main.dart';
import 'package:unity/screen/register_screen.dart';
import 'package:unity/services/auth_storage.dart';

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
    
    // Custom Scheme: peersunity://register?ref=CODE
    if (uri.scheme == 'peersunity') {
      final refCode = uri.queryParameters['ref'];
      if (refCode != null && refCode.isNotEmpty) {
        _navigateToRegistration(refCode);
      }
    }
    // Universal Link: https://peersunity.com/register?ref=CODE
    else if (uri.host == 'peersunity.com' && uri.path.contains('register')) {
      final refCode = uri.queryParameters['ref'];
      if (refCode != null && refCode.isNotEmpty) {
        _navigateToRegistration(refCode);
      }
    }
  }

  void _navigateToRegistration(String refCode) {
    debugPrint('[DeepLink] Navigating to registration with code: $refCode');
    
    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) return;

    // Use a small delay to ensure the navigator is ready
    Future.microtask(() async {
      // If user is already logged in, don't show registration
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

  void dispose() {
    _linkSubscription?.cancel();
  }
}
