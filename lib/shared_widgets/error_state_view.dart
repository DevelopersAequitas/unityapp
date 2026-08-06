import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Global error widget used across the entire application.
class ErrorStateView extends StatelessWidget {
  final VoidCallback onRetry;
  final String? errorMessage;
  final String? screenName;

  const ErrorStateView({
    super.key,
    required this.onRetry,
    String? errorMessage,
    this.screenName,
    // Legacy positional aliases kept for backward compat
    String? message,
  }) : errorMessage = errorMessage ?? message;

  @override
  Widget build(BuildContext context) {
    final msg = errorMessage?.toLowerCase() ?? '';
    final isOffline = msg.contains('timed out') ||
        msg.contains('timeout') ||
        msg.contains('network') ||
        msg.contains('connection') ||
        msg.contains('host') ||
        msg.contains('socket');

    final title = isOffline ? 'Connection Lost' : 'Something went wrong';
    final description = isOffline
        ? 'You are offline. Connect to network.'
        : (errorMessage != null && errorMessage!.isNotEmpty
            ? errorMessage!
            : 'An unexpected error occurred. Please try again.');

    final icon = isOffline ? Icons.wifi_off_rounded : Icons.error_outline_rounded;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColor.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: AppColor.primary,
              ),
            ),  
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.emptyStateTitle.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AppTypography.emptyStateBody.copyWith(
                color: const Color(0xFF64748B),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
