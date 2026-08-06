import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

enum SnackBarType { success, error, info, warning }

class AppSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.hideCurrentSnackBar();

    String displayMessage = message;
    final lowerMsg = message.toLowerCase();
    final isOffline = lowerMsg.contains('timed out') ||
        lowerMsg.contains('timeout') ||
        lowerMsg.contains('network') ||
        lowerMsg.contains('connection') ||
        lowerMsg.contains('host') ||
        lowerMsg.contains('socket') ||
        lowerMsg.contains('offline');

    if (isOffline) {
      displayMessage = "You are offline. Connect to network.";
    }

    Color backgroundColor;
    IconData icon;

    switch (type) {
      case SnackBarType.success:
        backgroundColor = AppColor.success;
        icon = Icons.check_circle_outline;
        break;
      case SnackBarType.error:
        backgroundColor = AppColor.error;
        icon = Icons.error_outline;
        break;
      case SnackBarType.warning:
        backgroundColor = AppColor.warning;
        icon = Icons.warning_amber_rounded;
        break;
      case SnackBarType.info:
        backgroundColor = AppColor.buttonbackgroundcolor;
        icon = Icons.info_outline;
        break;
    }

    final isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayMessage,
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        duration: duration,
        behavior: isKeyboardVisible
            ? SnackBarBehavior.fixed
            : SnackBarBehavior.floating,
        shape: isKeyboardVisible
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              )
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: isKeyboardVisible ? null : const EdgeInsets.all(16),
        elevation: 4,
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    show(context, message: message, type: SnackBarType.success);
  }

  static void showError(BuildContext context, String message) {
    show(context, message: message, type: SnackBarType.error);
  }

  static void showWarning(BuildContext context, String message) {
    show(context, message: message, type: SnackBarType.warning);
  }

  static void showInfo(BuildContext context, String message) {
    show(context, message: message, type: SnackBarType.info);
  }
}
