import 'package:flutter/material.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:audioplayers/audioplayers.dart';

/// CoinNotificationDialog - Shows a notification when coins increase
///
/// Displays a congratulatory message with the coin amount earned
class CoinNotificationDialog extends StatelessWidget {
  final int coinsEarned;
  final String message;

  static final AudioPlayer _audioPlayer = AudioPlayer();

  const CoinNotificationDialog({
    super.key,
    required this.coinsEarned,
    this.message = 'Coins Earned',
  });

  static bool _isShowing = false;
  static DateTime? _lastShownTime;

  /// Play only the coin reward sound (no dialog).
  /// Respects the user's "Notification Sound" setting.
  static Future<void> playSoundOnly() async {
    final playSound = await SettingsPreferencesService.getNotificationSound();
    if (!playSound) return;
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/coin_reward.mp3'));
    } catch (_) {
      // Ignore audio errors so they don't break the UI
    }
  }

  /// Show the notification dialog.
  /// Sound is played only if "Notification Sound" setting is on.
  static Future<void> show(
    BuildContext context, {
    required int coinsEarned,
    String message = 'Coins Earned',
  }) async {
    final now = DateTime.now();
    if (_isShowing) return;
    if (_lastShownTime != null &&
        now.difference(_lastShownTime!).inMilliseconds < 1500) {
      return;
    }

    _isShowing = true;
    _lastShownTime = now;

    await playSoundOnly();
    if (!context.mounted) {
      _isShowing = false;
      return;
    }

    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (context) =>
          CoinNotificationDialog(coinsEarned: coinsEarned, message: message),
    ).then((_) {
      _isShowing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColor.buttonbackgroundcolor, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close button
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: Icon(
                  Icons.close,
                  color: AppColor.buttonbackgroundcolor,
                  size: 24,
                ),
                onPressed: () => Navigator.of(context).pop(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ),
            const SizedBox(height: 8),
            // Congratulations message
            Text(
              'Congratulations! You have earned',
              style: AppTypography.body.copyWith(
                color: AppColor.buttonbackgroundcolor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // Coin amount
            Text(
              coinsEarned.toString(),
              style: AppTypography.headingLarge.bold
                  .withColor(AppColor.buttonbackgroundcolor)
                  .withSize(48),
            ),
            const SizedBox(height: 8),
            // Message
            Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.buttonbackgroundcolor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
