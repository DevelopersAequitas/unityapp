import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/services/version_check_service.dart';
import 'package:unity/widgets/force_update_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/screen/welcomescreen.dart';

/// SplashScreen - Initial screen that checks authentication state
///
/// Navigation Flow:
/// 1. App starts → SplashScreen is shown
/// 2. Check if token exists in AuthStorage (persists across app updates)
/// 3. If token exists → Sync AuthBloc, navigate to HomeScreen
/// 4. If no token → Navigate to WelcomeScreen (user needs to login)
///
/// Token Persistence:
/// - Uses dual storage (secure storage + SharedPreferences)
/// - Survives app updates - user stays logged in when new version is installed
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  /// Initialize app: Check updates first, then check authentication
  ///
  /// Flow:
  /// 1. Check for force update (blocking - must update)
  /// 2. Check for new features (optional - can skip)
  /// 3. Check authentication and navigate to appropriate screen
  Future<void> _initializeApp() async {
    try {
      // Check for force update first (this is blocking)
      await _checkForceUpdate();

      // Then check for new features (optional update)
      // await _checkNewFeatures();

      // Finally, check auth and navigate
      if (mounted) {
        await _checkAuthAndNavigate();
      }
    } catch (e) {
      print('Error during app initialization: $e');
      // On error, still attempt to navigate based on auth
      if (mounted) {
        await _checkAuthAndNavigate();
      }
    }
  }

  /// Checks authentication state and navigates accordingly
  ///
  /// This method:
  /// 1. Checks if user is logged in via AuthStorage (immediately, no delay)
  /// 2. If logged in → Navigate directly to HomeScreen
  /// 3. If not logged in → Navigate to WelcomeScreen
  ///
  /// IMPORTANT: This ensures logged-in users go directly to HomeScreen
  /// without seeing login/register screens when they reopen the app.
  Future<void> _checkAuthAndNavigate() async {
    // Small delay to show splash screen (optional - can be removed for instant navigation)
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    try {
      // Check if user is logged in by checking token
      // This check persists across app restarts
      // Priority: Check token directly first (most reliable method)
      final token = await _authStorage.getToken();
      final hasValidToken =
          token != null && token.isNotEmpty && token.trim().isNotEmpty;

      if (!mounted) return;

      // User is logged in if token exists and is valid
      if (hasValidToken) {
        // Load cached membership_status so premium gates work immediately,
        // before HomeScreen's profile API call finishes.
        await AccessControlService.loadFromStorage();

        // Preload chats and messages in background while user navigates
        // This ensures instant message loading when they open ChatListScreen
        _preloadChatCache();

        // Initialize FCM: register token & set up notification-tap navigation.
        PushNotificationService.instance.init();

        // Sync AuthBloc so state is consistent across the app
        context.read<AuthBloc>().add(AuthLoggedIn(token));
        // ✅ USER IS LOGGED IN → Navigate directly to MainLayoutScreen
        // Token persists across app updates - no re-login needed
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainLayoutScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      } else {
        // ❌ USER IS NOT LOGGED IN → Navigate to WelcomeScreen (login/register)
        // Using pushAndRemoveUntil to clear entire navigation stack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      }
    } catch (e) {
      // On error, navigate to WelcomeScreen (safe default)
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      }
    }
  }

  /// Check for force update and show full-screen blocking screen if required
  ///
  /// Force update is blocking - user cannot dismiss it
  /// User MUST update to continue using the app
  Future<void> _checkForceUpdate() async {
    try {
      final updateInfo = await VersionCheckService.getUpdateInfo();
      final currentVersion = await VersionCheckService.getCurrentVersion();

      if (updateInfo != null && updateInfo.isForceUpdateRequired && mounted) {
        // Navigate to full-screen force update screen (blocking)
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => ForceUpdateScreen(
              latestVersion: updateInfo.latestVersion ?? '1.0.0',
              currentVersion: currentVersion,
              appStoreUrl: updateInfo.appStoreUrl,
              playStoreUrl: updateInfo.playStoreUrl,
            ),
          ),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      print('Error checking for force update: $e');
    }
  }

  /// Check for new features/optional update and show info dialog
  ///
  /// New features update is optional - user can dismiss and continue
  // Future<void> _checkNewFeatures() async {
  //   try {
  //     final updateInfo = await VersionCheckService.getUpdateInfo();

  //     if (updateInfo != null &&
  //         updateInfo.isOptionalUpdateAvailable &&
  //         mounted) {
  //       // Show new features dialog (dismissible)
  //       await UpdateDialogs.showNewFeaturesDialog(
  //         context,
  //         title: 'New Version Available',
  //         message:
  //             'A new version (v${updateInfo.latestVersion}) of Peers Global Unity is available with new features and improvements.',
  //         newFeaturesMessage:
  //             'Please update to get the latest features and bug fixes.',
  //         appStoreUrl: updateInfo.appStoreUrl,
  //         playStoreUrl: updateInfo.playStoreUrl,
  //       );

  //       // User can dismiss and continue, or choose to update
  //     }
  //   } catch (e) {
  //     print('Error checking for new features: $e');
  //   }
  // }

  /// Preload chats and messages in background without blocking navigation
  Future<void> _preloadChatCache() async {
    try {
      final chatService = ChatService();
      final chatCacheService = ChatCacheService();

      // Load chats from API (pagination: page 1, per_page 50)
      final chats = await chatService.getChats();

      // Cache each chat and load messages for most recent chats
      for (int i = 0; i < chats.length && i < 5; i++) {
        final chat = chats[i];
        chatCacheService.updateChat(chat);

        // Load last 20 messages for each chat
        try {
          final messages = await chatService.getMessages(chat.id, perPage: 20);
          chatCacheService.addMessagesToCache(chat.id, messages);
        } catch (e) {
          // Silently fail for individual message loads
        }
      }
    } catch (e) {
      // Silently fail - preloading is not critical
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo
            Container(
              constraints: const BoxConstraints(maxHeight: 250, maxWidth: 300),
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              child: Image.asset(
                AppAssets.peersGlobalLogo,
                fit: BoxFit.contain,
                alignment: Alignment.center,
              ),
            ),
            const SizedBox(height: 20),
            // Loading indicator (optional - shows app is checking auth)
            const CircularProgressIndicator(strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}
