import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/support/presentation/screens/submit_ticket_screen.dart';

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
    final isServerDbError = msg.contains('sqlstate') ||
        msg.contains('pgsql') ||
        msg.contains('mysql') ||
        msg.contains('queryexception') ||
        msg.contains('database') ||
        msg.contains('column') ||
        msg.contains('table') ||
        msg.contains('undefined column');

    final isOffline = !isServerDbError && (
        msg.contains('timed out') ||
        msg.contains('timeout') ||
        msg.contains('failed host lookup') ||
        msg.contains('no address associated with hostname') ||
        msg.contains('network is unreachable') ||
        msg.contains('socketexception') ||
        msg.contains('you are offline'));

    final title = isOffline
        ? 'Connection Lost'
        : (isServerDbError ? 'Server Error' : 'Something went wrong');
    final description = isOffline
        ? 'You are offline. Connect to network.'
        : (isServerDbError && AppEnvironment.flavor == Flavor.dev
            ? 'Backend database error: A database column or table is missing on the server (deleted_for_users).'
            : _getFriendlyErrorMessage(errorMessage));

    final icon = isOffline
        ? Icons.wifi_off_rounded
        : (isServerDbError ? Icons.dns_rounded : Icons.error_outline_rounded);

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
                color: AppColor.primary.withValues(alpha: 0.08),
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
            if (!isOffline) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _handleSupportFlow(context),
                icon: const Icon(Icons.help_outline_rounded, size: 18),
                label: const Text('Help & Support'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColor.primary,
                  side: BorderSide(color: AppColor.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _handleSupportFlow(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Help & Support',
            style: AppTypography.h3.copyWith(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Would you like to attach a screenshot of the error to help us resolve the issue faster?',
            style: TextStyle(height: 1.4),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _navigateToSupport(context, null);
                  },
                  child: Text(
                    'No, Continue',
                    style: TextStyle(color: AppColor.primary),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    final picker = ImagePicker();
                    try {
                      final XFile? image = await picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 85,
                      );
                      if (image != null) {
                        if (context.mounted) {
                          _navigateToSupport(context, image.path);
                        }
                      }
                    } catch (e) {
                      debugPrint('Error picking screenshot: $e');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Attach Screenshot'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _navigateToSupport(BuildContext context, String? screenshotPath) {
    final description = 'Screen Name: ${screenName ?? 'Unknown'}\n\n'
        'Error Details:\n${errorMessage ?? 'An unexpected error occurred.'}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubmitTicketScreen(
          initialSubject: 'Technical Issue',
          initialDescription: description,
          preSelectedScreenshotPath: screenshotPath,
          screenName: screenName,
        ),
      ),
    );
  }

  String _getFriendlyErrorMessage(String? error) {
    if (error == null || error.trim().isEmpty) {
      return 'An unexpected error occurred. Please try again.';
    }

    final lower = error.toLowerCase();

    // Check if it matches typical technical exception signatures, crash keywords, or is too long/multiline
    final isTechnical = lower.contains('exception') ||
        lower.contains('error:') ||
        lower.contains('type error') ||
        lower.contains('null pointer') ||
        lower.contains('failed') ||
        lower.contains('rangeerror') ||
        lower.contains('unhandled') ||
        lower.contains('stacktrace') ||
        lower.contains('dioerror') ||
        lower.contains('_type') ||
        lower.contains('instantiation') ||
        lower.contains('null is not a subtype') ||
        lower.contains('sql') ||
        lower.contains('database') ||
        lower.contains('syntax error') ||
        error.contains('\n') ||
        error.length > 150;

    if (isTechnical) {
      return 'Something went wrong on our end. Please try again or contact support if the issue persists.';
    }

    return error;
  }
}
