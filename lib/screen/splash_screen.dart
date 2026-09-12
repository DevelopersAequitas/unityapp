import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/screen/login_screen.dart';
import 'dart:io';
import 'dart:convert';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/widgets/app_block_dialog.dart';
import 'package:unity/services/os_version_check_service.dart';
import 'package:unity/widgets/os_update_required_dialog.dart';

import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_cache_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/features/auth/presentation/screens/pending_approval_screen.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/maintenance_service.dart';
import 'package:unity/features/maintenance/presentation/screens/maintenance_screen.dart';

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

  Future<void> _initializeApp() async {
    try {
      // Fetch dynamic configuration from server early in boot sequence
      await AppConfigService.instance.fetchFromServer();
      if (mounted) {
        setState(() {}); // Rebuild to load the dynamic splash settings/colors immediately
      }

      // ── OS Version Gate ────────────────────────────────────────────────
      // Check if the device OS meets the minimum version required by the
      // latest backend release. If not, show a blocking dialog and stop.
      if (mounted) {
        final osCheck = await OsVersionCheckService.check();
        if (osCheck.needsOsUpdate && mounted) {
          debugPrint(
            '[SplashScreen] OS update required: '
            'device=${osCheck.currentVersion}, '
            'min=${osCheck.requiredVersion}',
          );
          await OsUpdateRequiredDialog.show(context, result: osCheck);
          // Dialog is non-dismissible — execution never resumes here.
          return;
        }
      }
      // ── End OS Version Gate ────────────────────────────────────────────

      // ── Maintenance Mode Gate ──────────────────────────────────────────
      // If backend maintenance is currently active, block and route directly to MaintenanceScreen
      if (mounted) {
        final isMaintenance = await MaintenanceService.instance.isMaintenanceActive();
        if (isMaintenance && mounted) {
          debugPrint(
            '[SplashScreen] Maintenance is active. Directing to MaintenanceScreen...',
          );
          Navigator.of(context).pushAndRemoveUntil(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const MaintenanceScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
              transitionDuration: const Duration(milliseconds: 500),
            ),
            (route) => false,
          );
          return;
        }
      }
      // ── End Maintenance Mode Gate ──────────────────────────────────────

      if (mounted) {
        await _checkAuthAndNavigate();
      }
    } catch (e) {
      debugPrint('Error during app initialization: $e');
      if (mounted) {
        await _checkAuthAndNavigate();
      }
    }
  }

  Future<void> _checkAuthAndNavigate() async {
    final startTime = DateTime.now();

    try {
      await AccessControlService.loadFromStorage();
      _preloadChatCache();
      
      // Initialize FCM service - this registers all listeners
      await PushNotificationService.instance.init();
      
      // On iOS, ensure notification handlers are set up BEFORE token regeneration
      // This is critical for handling app-launched-by-notification scenarios
      if (Platform.isIOS) {
        debugPrint('[SplashScreen] iOS: Waiting 500ms for notification handlers to be ready...');
        await Future.delayed(const Duration(milliseconds: 500));
      }
      
      // Note: Token regeneration is now handled by AuthBloc._onAuthLoggedIn()
      // when the user is logged in, to avoid duplicate calls
      
      // Pre-warm the members cache early in the background (non-blocking)
      MembersCacheService.instance.preWarm();

      final token = await _authStorage.getToken();
      final hasValidToken =
          token != null && token.isNotEmpty && token.trim().isNotEmpty;

      // 2.5 seconds total for a snappy but smooth feel
      final elapsed = DateTime.now().difference(startTime);
      if (elapsed.inMilliseconds < 2500) {
        await Future.delayed(
          Duration(milliseconds: 2500 - elapsed.inMilliseconds),
        );
      }

      if (!mounted) return;

      if (hasValidToken) {
        final isPending = await _authStorage.isPendingApproval();
        if (isPending) {
          final isApproved = await _checkIfAccountApproved(token);
          if (!mounted) return;
          if (isApproved) {
            await _authStorage.clearPendingApproval();
            if (!mounted) return;
            _updateTimezoneInBackground();
            context.read<AuthBloc>().add(AuthLoggedIn(token));

            final bool isFampreneur = AppEnvironment.product == Product.fampreneur;
            final bool hasCompletedOffer = await _authStorage.hasCompletedPostApprovalOffer();
            if (!mounted) return;

            if (isFampreneur && !hasCompletedOffer) {
              Navigator.of(context).pushAndRemoveUntil(
                SubscriptionScreen.route(isPostApproval: true),
                (Route<dynamic> route) => false,
              );
              return;
            }

            Navigator.of(context).pushAndRemoveUntil(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    const MainLayoutScreen(),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                transitionDuration: const Duration(milliseconds: 800),
              ),
              (Route<dynamic> route) => false,
            );
            return;
          } else {
            final stillPending = await _authStorage.isPendingApproval();
            if (!stillPending) {
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                  (Route<dynamic> route) => false,
                );
              }
              return;
            }

            Navigator.of(context).pushAndRemoveUntil(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    const PendingApprovalScreen(),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                transitionDuration: const Duration(milliseconds: 800),
              ),
              (Route<dynamic> route) => false,
            );
            return;
          }
        }

        final tokenVerification = await _verifyBearerToken(token);
        if (!mounted) return;

        if (tokenVerification.isExpired) {
          await AppBlockDialog.show(
            context,
            title: 'Logged In On Another Device',
            message: tokenVerification.message ??
                'You have logged in on another device. Please log in again to continue.',
          );
          return;
        }

        _updateTimezoneInBackground();
        context.read<AuthBloc>().add(AuthLoggedIn(token));
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const MainLayoutScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 800),
          ),
          (Route<dynamic> route) => false,
        );
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const WelcomeScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 800),
          ),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (Route<dynamic> route) => false,
        );
      }
    }
  }

  Future<({bool isExpired, String? message})> _verifyBearerToken(String token) async {
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        '/profile',
        requiresAuth: true,
        suppressDialog: true,
      );

      if (response.statusCode == 401) {
        await _authStorage.clearToken();
        String? serverMsg;
        try {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            serverMsg = data['message']?.toString() ?? data['error']?.toString();
          }
        } catch (_) {}

        return (
          isExpired: true,
          message: serverMsg ??
              'You have logged in on another device. Please log in again to continue.'
        );
      }
      return (isExpired: false, message: null);
    } catch (e) {
      debugPrint('[SplashScreen] Bearer token verification network exception: $e');
      return (isExpired: false, message: null);
    }
  }

  Future<bool> _checkIfAccountApproved(String token) async {
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        '/profile',
        requiresAuth: true,
        suppressDialog: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        Map<String, dynamic> data = {};
        if (body is Map<String, dynamic>) {
          if (body['data'] is Map<String, dynamic>) {
            data = Map<String, dynamic>.from(body['data'] as Map);
          } else {
            data = Map<String, dynamic>.from(body);
          }
        }

        final status = (data['status'] ?? data['approval_status'] ?? '').toString().toLowerCase().trim();
        final isApproved = data['is_approved'];
        final isActive = data['is_active'];

        final isRejected = status == 'rejected' ||
            status == 'declined' ||
            status == 'disapproved' ||
            status == 'cancelled';

        if (isRejected) {
          await _authStorage.clearPendingApproval();
          await _authStorage.clearToken();
          return false;
        }

        if (status == 'pending' ||
            status == 'under_review' ||
            status == 'review' ||
            status == 'unapproved' ||
            isApproved == false ||
            isApproved == 0 ||
            isApproved == '0' ||
            isActive == false ||
            isActive == 0 ||
            isActive == '0') {
          return false;
        }
        return true;
      } else if (response.statusCode == 403) {
        String msg = '';
        String stat = '';
        try {
          final body = jsonDecode(response.body);
          if (body is Map) {
            msg = (body['message'] ?? body['error'] ?? body['reason'] ?? '').toString().toLowerCase();
            stat = (body['status'] ?? body['approval_status'] ?? '').toString().toLowerCase();
          }
        } catch (_) {}

        final isExplicitlyRejected = stat == 'rejected' ||
            stat == 'declined' ||
            stat == 'disapproved' ||
            stat == 'cancelled' ||
            msg.contains('reject') ||
            msg.contains('declin') ||
            msg.contains('disapprov') ||
            msg.contains('cancelled') ||
            msg.contains('denied');

        if (isExplicitlyRejected) {
          await _authStorage.clearPendingApproval();
          await _authStorage.clearToken();
        }
        return false;
      }
      return false;
    } catch (e) {
      debugPrint('[SplashScreen] _checkIfAccountApproved error: $e');
      return false;
    }
  }



  Future<void> _preloadChatCache() async {
    try {
      final chatService = ChatService();
      final chatCacheService = ChatCacheService();
      final chats = await chatService.getChats();
      for (int i = 0; i < chats.length && i < 5; i++) {
        final chat = chats[i];
        chatCacheService.updateChat(chat);
        try {
          final messages = await chatService.getMessages(chat.id);
          chatCacheService.addMessagesToCache(chat.id, messages);
        } catch (e) {
          // Ignore
        }
      }
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _updateTimezoneInBackground() async {
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      final profileService = ProfileService();
      final response = await profileService.updateTimezone(timezone.identifier);
      debugPrint('[TimezoneUpdate] Background timezone update response: $response');
    } catch (e) {
      debugPrint('[TimezoneUpdate] Error updating timezone in background: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Pure white background as requested
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Layered Entrance: Zoom-in + Fade + Subtle Slide
            Hero(
                  tag: 'app_logo',
                  child: AppAssets.getDynamicSplashLogo(
                    width: 200.0,
                    fit: BoxFit.contain,
                  ),
                )
                .animate()
                .fade(duration: 800.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.6, 0.6),
                  end: const Offset(1.0, 1.0),
                  duration: 1200.ms,
                  curve: Curves.easeOutBack, // Very subtle professional bounce
                )
                .slideY(
                  begin: 0.2,
                  end: 0,
                  duration: 1000.ms,
                  curve: Curves.easeOut,
                )
                .shimmer(
                  delay: 1500.ms,
                  duration: 1000.ms,
                  color: Colors.blue.withValues(alpha: 0.05),
                ),

            const SizedBox(height: 28),

            // "Floating" Reveal for Slogan 
            Text(
                  "",
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey.shade500,
                    letterSpacing: 1.2,
                  ),
                )
                .animate()
                .fade(delay: 800.ms, duration: 800.ms)
                .slideY(
                  begin: 0.5,
                  end: 0,
                  duration: 800.ms,
                  curve: Curves.easeOut,
                ),
          ],
        ),
      ),
    );
  }
}

