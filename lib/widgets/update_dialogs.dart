import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';

/// UpdateDialogs - Displays force update and new features dialogs
class UpdateDialogs {
  /// Show force update dialog (cannot dismiss)
  /// User MUST update to continue using the app
  static Future<void> showForceUpdateDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String? appStoreUrl,
    required String? playStoreUrl,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User cannot dismiss this dialog
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColor.errorLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.system_update,
                  color: AppColor.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColor.textHeading,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(
                  color: AppColor.textPrimary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.infoLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColor.info, width: 1),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColor.info, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This update is required to continue using the app.',
                        style: TextStyle(color: AppColor.info, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.error,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  _openStoreLink(appStoreUrl, playStoreUrl);
                },
                child: const Text(
                  'Update Now',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Show new features update dialog (can dismiss)
  /// User CAN dismiss and use the app, but is prompted to update
  static Future<void> showNewFeaturesDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String? newFeaturesMessage,
    required String? appStoreUrl,
    required String? playStoreUrl,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true, // User can dismiss this dialog
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColor.successLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.new_releases,
                  color: AppColor.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColor.textHeading,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(
                  color: AppColor.textPrimary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              if (newFeaturesMessage != null &&
                  newFeaturesMessage.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColor.primary, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'What\'s New:',
                        style: TextStyle(
                          color: AppColor.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        newFeaturesMessage,
                        style: const TextStyle(
                          color: AppColor.primary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.warningLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColor.warning, width: 1),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: AppColor.warning,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Update to get the latest features and improvements.',
                        style: TextStyle(color: AppColor.warning, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Maybe Later',
                style: TextStyle(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.success,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  _openStoreLink(appStoreUrl, playStoreUrl);
                },
                child: const Text(
                  'Update',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Open the appropriate app store link based on platform
  static Future<void> _openStoreLink(
    String? appStoreUrl,
    String? playStoreUrl,
  ) async {
    try {
      String? url;

      // Check platform and use appropriate store URL
      if (Platform.isIOS) {
        // iOS: Use App Store URL
        url =
            appStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      } else if (Platform.isAndroid) {
        // Android: Use Play Store URL
        url =
            playStoreUrl ??
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else {
        // Fallback for other platforms
        url =
            appStoreUrl ??
            playStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      }

      if (url.isNotEmpty) {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        } else {
          debugPrint('Could not launch URL: $url');
        }
      }
    } catch (e) {
      debugPrint('Error opening store link: $e');
    }
  }
}
