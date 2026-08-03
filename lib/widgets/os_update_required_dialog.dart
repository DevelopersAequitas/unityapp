import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/os_version_check_service.dart';

/// A non-dismissible blocking dialog shown when the user's device OS is below
/// the minimum version required by the latest app release.
///
/// The user cannot close it via back button or tapping outside —
/// they MUST update their device OS to continue.
///
/// Usage:
/// ```dart
/// await OsUpdateRequiredDialog.show(context, result: checkResult);
/// ```
class OsUpdateRequiredDialog {
  OsUpdateRequiredDialog._();

  static Future<void> show(
    BuildContext context, {
    required OsCheckResult result,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: _OsUpdateDialogContent(result: result),
      ),
    );
  }
}

class _OsUpdateDialogContent extends StatelessWidget {
  final OsCheckResult result;

  const _OsUpdateDialogContent({required this.result});

  @override
  Widget build(BuildContext context) {
    final isAndroid = Platform.isAndroid;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Icon ──────────────────────────────────────────────────────
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isAndroid ? Icons.android : Icons.phone_iphone,
                size: 38,
                color: AppColor.primary,
              ),
            ),
            const SizedBox(height: 20),

            // ── Title ─────────────────────────────────────────────────────
            Text(
              'OS Update Required',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 12),

            // ── Description ───────────────────────────────────────────────
            Text(
              'This version of the app requires '
              '${result.platform} ${result.requiredVersion ?? ''} or later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                color: AppColor.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),

            // ── Current vs Required chip ──────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColor.warningLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColor.warning.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColor.warning,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Your device: ${result.platform} ${result.currentVersion ?? 'Unknown'}  •  Required: ${result.platform} ${result.requiredVersion ?? ''}+',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.warning,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── Steps note ────────────────────────────────────────────────
            Text(
              isAndroid
                  ? 'Go to Settings → Software Update to install the latest Android version.'
                  : 'Go to Settings → General → Software Update to install the latest iOS.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColor.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            // ── Button ────────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openUpdateGuide(isAndroid),
                icon: const Icon(Icons.system_update_alt_rounded, size: 18),
                label: const Text('How to Update'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUpdateGuide(bool isAndroid) async {
    // Opens the official OS update guide page
    final url = isAndroid
        ? 'https://support.google.com/android/answer/7680439'
        : 'https://support.apple.com/en-us/111900'; // iOS update guide
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[OsUpdateDialog] Could not open guide: $e');
    }
  }
}
