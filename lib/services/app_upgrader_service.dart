import 'package:flutter/material.dart';
import 'package:upgrader/upgrader.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/version_check_service.dart';
import 'package:unity/widgets/store_update_sheet.dart';

/// AppUpgraderService - Unified manager for store in-app updates using the `upgrader` package
/// combined with native Google Play and Apple App Store sheets.
class AppUpgraderService {
  AppUpgraderService._();

  static Upgrader? _upgraderInstance;

  /// Creates or retrieves configured [Upgrader] instance
  static Upgrader getUpgrader({bool isForceUpdate = false}) {
    _upgraderInstance = Upgrader(
      durationUntilAlertAgain: isForceUpdate
          ? Duration.zero
          : const Duration(days: 1),
    );

    return _upgraderInstance!;
  }

  /// Checks for updates and displays the native store sheet / alert
  static Future<bool> checkAndShowUpdate(
    BuildContext context, {
    bool force = false,
  }) async {
    try {
      final isForce = force ||
          await VersionCheckService.isForceUpdateRequired();

      if (isForce && context.mounted) {
        final updateInfo = await VersionCheckService.checkForUpdates();
        if (context.mounted) {
          await StoreUpdateSheet.show(
            context,
            appStoreUrl: updateInfo?.appStoreUrl ?? AppEnvironment.appStoreUrl,
            playStoreUrl: updateInfo?.playStoreUrl ?? AppEnvironment.playStoreUrl,
            isForceUpdate: true,
            currentVersion: updateInfo?.currentVersion,
            latestVersion: updateInfo?.latestVersion,
            releaseNotes: updateInfo?.releaseNotes,
          );
          return true;
        }
      } else {
        final updateInfo = await VersionCheckService.checkForUpdates();
        if (updateInfo != null &&
            updateInfo.isOptionalUpdateAvailable &&
            context.mounted) {
          await StoreUpdateSheet.show(
            context,
            appStoreUrl: updateInfo.appStoreUrl ?? AppEnvironment.appStoreUrl,
            playStoreUrl: updateInfo.playStoreUrl ?? AppEnvironment.playStoreUrl,
            isForceUpdate: false,
            currentVersion: updateInfo.currentVersion,
            latestVersion: updateInfo.latestVersion,
            releaseNotes: updateInfo.releaseNotes,
          );
          return true;
        }
      }
    } catch (e) {
      debugPrint('[AppUpgraderService] Error checking update: $e');
    }
    return false;
  }
}
