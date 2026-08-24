import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/services/version_check_service.dart';
import 'package:unity/widgets/update_dialogs.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

/// AppUpdateManager - Programmatically controls update checks & background downloads
/// based on user configuration settings.
class AppUpdateManager {
  static final _shorebird = ShorebirdUpdater();
  static bool _isProcessingUpdates = false;

  /// Runs the full update verification sequence.
  static Future<void> checkAndProcessUpdates(BuildContext context) async {
    if (_isProcessingUpdates) {
      debugPrint('[AppUpdateManager] Update check is already in progress. Skipping duplicate run.');
      return;
    }
    _isProcessingUpdates = true;
    try {
      // 1. Mandatory Check: Always check for Force Updates from backend API first.
      // Force update overrides user preferences as the app cannot continue without it.
      final updateModel = await VersionCheckService.checkForUpdates();
      if (updateModel != null && updateModel.isForceUpdateRequired) {
        debugPrint('[AppUpdateManager] Force update required. Redirecting user...');
        if (context.mounted) {
          await UpdateDialogs.showForceUpdateDialog(
            context,
            title: 'Update Required',
            message: 'A mandatory app update is available. Please update to continue.',
            appStoreUrl: updateModel.appStoreUrl,
            playStoreUrl: updateModel.playStoreUrl,
            currentVersion: updateModel.currentVersion,
            latestVersion: updateModel.latestVersion,
            releaseNotes: updateModel.releaseNotes,
          );
        }
        return; // Halt process; user is blocked on force update screen
      } else if (updateModel != null && updateModel.isOptionalUpdateAvailable) {
        if (context.mounted) {
          await UpdateDialogs.showNewFeaturesDialog(
            context,
            appStoreUrl: updateModel.appStoreUrl,
            playStoreUrl: updateModel.playStoreUrl,
            currentVersion: updateModel.currentVersion,
            latestVersion: updateModel.latestVersion,
            releaseNotes: updateModel.releaseNotes,
          );
        }
      }

      // 2. Load User Settings
      final isAutoUpdateEnabled = await SettingsPreferencesService.getAutoUpdateApp();
      final allowAnyNetwork = await SettingsPreferencesService.getAllowUpdatesOverAnyNetwork();
      final notifyAvailable = await SettingsPreferencesService.getNotifyUpdateAvailable();

      if (!isAutoUpdateEnabled) {
        debugPrint('[AppUpdateManager] Auto-update is disabled by user settings.');
        return;
      }

      // 3. Connectivity Verification
      if (!allowAnyNetwork) {
        final connectivityResult = await Connectivity().checkConnectivity();
        if (!connectivityResult.contains(ConnectivityResult.wifi)) {
          debugPrint('[AppUpdateManager] Update check deferred. Wi-Fi required but current connection is cellular/offline ($connectivityResult).');
          return;
        }
      }

      // 4. Shorebird Patch Engine Check
      debugPrint('[AppUpdateManager] Checking for Shorebird patches...');
      final status = await _shorebird.checkForUpdate();
      final isPatchAvailable = status == UpdateStatus.outdated;

      if (isPatchAvailable) {
        debugPrint('[AppUpdateManager] New Shorebird patch found. Starting download...');

        if (notifyAvailable && context.mounted) {
          AppSnackBar.showInfo(
            context,
            'Downloading app update in the background...',
          );
        }

        // Trigger background download of the patch
        await _shorebird.update();
        debugPrint('[AppUpdateManager] Shorebird patch downloaded successfully.');

        if (notifyAvailable && context.mounted) {
          AppSnackBar.showSuccess(
            context,
            'App update downloaded. Restart the app to apply changes.',
          );
        }
      } else {
        debugPrint('[AppUpdateManager] No new patches found.');
      }
    } catch (e) {
      debugPrint('[AppUpdateManager] Error processing updates: $e');
    } finally {
      _isProcessingUpdates = false;
    }
  }
}
