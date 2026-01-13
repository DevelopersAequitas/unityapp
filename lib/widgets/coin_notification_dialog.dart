import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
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
    this.message = 'Peers Global Coins for P2P Meeting',
  });

  /// Play only the coin reward sound (no dialog)
  static Future<void> playSoundOnly() async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/coin_reward.mp3'));
    } catch (_) {
      // Ignore audio errors so they don't break the UI
    }
  }

  /// Show the notification dialog
  static Future<void> show(
    BuildContext context, {
    required int coinsEarned,
    String message = 'Peers Global Coins for P2P Meeting',
  }) async {
    // Play a short coin reward sound when the dialog appears
    await playSoundOnly();

    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (context) => CoinNotificationDialog(
        coinsEarned: coinsEarned,
        message: message,
      ),
    );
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
          border: Border.all(
            color: AppColor.buttonbackgroundcolor,
            width: 1.5,
          ),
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
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // Coin amount
            Text(
              coinsEarned.toString(),
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // Message
            Text(
              message,
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}


