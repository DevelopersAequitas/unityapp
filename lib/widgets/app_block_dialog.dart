import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/main.dart';

/// AppBlockDialog - Non-dismissible dialog shown when bearer token is expired 
/// or when user has logged in from another device.
class AppBlockDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onLoginAgain;

  const AppBlockDialog({
    super.key,
    this.title = 'Logged In On Another Device',
    this.message = 'You have logged in on another device. Please log in again to continue.',
    required this.onLoginAgain,
  });

  static bool _isShowing = false;

  /// Restarts the app from SplashScreen and clears all local storage & auth states
  static Future<void> _performAppRestartAndLogout(BuildContext context) async {
    await AuthStorage().clearToken();
    try {
      if (context.mounted) {
        context.read<AuthBloc>().add(const AuthLoggedOut());
      }
    } catch (_) {}

    _isShowing = false;

    final navContext = rootNavigatorKey.currentContext ?? context;
    if (navContext.mounted) {
      Navigator.of(navContext).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const SplashScreen(),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
        (Route<dynamic> route) => false,
      );
    }
  }

  /// Global static method to show session expired / app block dialog using rootNavigatorKey if needed
  static Future<void> showSessionExpiredDialogIfNeeded({
    String? title,
    String? message,
  }) async {
    if (_isShowing) return;

    // Do not show dialog if user is already logged out (token is null/empty)
    final token = await AuthStorage().getToken();
    if (token == null || token.isEmpty) return;

    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    _isShowing = true;
    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AppBlockDialog(
            title: title ?? 'Logged In On Another Device',
            message: message ??
                'You have logged in on another device. Please log in again to continue.',
            onLoginAgain: () => _performAppRestartAndLogout(dialogContext),
          ),
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  /// Show the dialog directly using a given BuildContext
  static Future<void> show(
    BuildContext context, {
    String title = 'Logged In On Another Device',
    String message =
        'You have logged in on another device. Please log in again to continue.',
  }) async {
    if (_isShowing) return;
    if (!context.mounted) return;

    _isShowing = true;
    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AppBlockDialog(
            title: title,
            message: message,
            onLoginAgain: () => _performAppRestartAndLogout(dialogContext),
          ),
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      elevation: 10,
      backgroundColor: Colors.white,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Icon Badge
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3ED), // Soft warm highlight container
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFFFD8C4),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.phonelink_lock_rounded,
                color: Color(0xFFE53935), // Red alert lock icon
                size: 36,
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 12),

            // Description / Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 28),

            // Log In Again Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onLoginAgain,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: AppColor.primary.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Log In Again',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
