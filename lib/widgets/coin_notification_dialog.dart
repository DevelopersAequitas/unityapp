import 'package:flutter/material.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:unity/widgets/coin_icon.dart';

/// CoinNotificationDialog - Shows a notification when coins increase
///
/// Displays a congratulatory message with the coin amount and optionally impact earned
class CoinNotificationDialog extends StatelessWidget {
  final int coinsEarned;
  final String message;
  final int? impactEarned;
  final String? activityName;

  // Track app start time to filter out old/stale past transactions
  static final DateTime appStartTime = DateTime.now();

  // Track if a dialog is already showing to prevent duplicates
  static bool _isShowing = false;
  
  // Track last shown time to prevent repeat notifications within short windows
  static DateTime? _lastShownTime;

  // Track last manually triggered dialog time to suppress subsequent automatic sync popups
  static DateTime? _lastManualShowTime;

  // Track unique transaction IDs already displayed to prevent double popping on state refresh
  static final Set<String> _shownTransactionIds = {};

  // Track last shown times per activity to prevent repeating manual dialogs on subsequent syncs
  static final Map<String, DateTime> _lastShownActivityTimes = {};

  const CoinNotificationDialog({
    super.key,
    required this.coinsEarned,
    this.message = 'Coins Earned',
    this.impactEarned,
    this.activityName,
  });

  /// Play only the coin reward sound (no dialog).
  /// Respects the user's "Notification Sound" setting.
  /// Creates a local player instance and disposes it after completion to prevent Android memory crashes.
  static Future<void> playSoundOnly() async {
    final playSound = await SettingsPreferencesService.getNotificationSound();
    if (!playSound) return;
    
    final player = AudioPlayer();
    try {
      player.onPlayerComplete.listen((_) {
        player.dispose();
      });
      await player.play(AssetSource('sounds/coin_reward.mp3'));
    } catch (_) {
      player.dispose(); // Ensure it is cleaned up on error
    }
  }

  /// Show the notification dialog.
  /// Sound is played only if "Notification Sound" setting is on.
  static Future<void> show(
    BuildContext context, {
    required int coinsEarned,
    String message = 'Coins Earned',
    int? impactEarned,
    String? activityName,
    String? transactionId,
    bool isManual = false,
  }) async {
    final now = DateTime.now();

    if (isManual) {
      _lastManualShowTime = now;
    } else {
      // If this is an automatic trigger, suppress it if a manual dialog was shown recently (30 seconds)
      if (_lastManualShowTime != null && now.difference(_lastManualShowTime!) < const Duration(seconds: 30)) {
        return;
      }
    }

    // 1. Prevent overlapping dialogs
    if (_isShowing) return;

    // 2. Prevent consecutive automatic dialog triggers within a 10-second throttle window
    if (!isManual && _lastShownTime != null && now.difference(_lastShownTime!) < const Duration(seconds: 10)) {
      return;
    }

    // 3. Prevent showing duplicate transaction IDs across sessions with SQLite persistence
    if (transactionId != null && transactionId.isNotEmpty) {
      if (_shownTransactionIds.contains(transactionId)) {
        return;
      }
      try {
        final alreadyShown = await DatabaseService.instance.get('shown_coin_tx_$transactionId');
        if (alreadyShown != null) {
          _shownTransactionIds.add(transactionId);
          return;
        }
      } catch (_) {}
      _shownTransactionIds.add(transactionId);
      try {
        await DatabaseService.instance.set('shown_coin_tx_$transactionId', true);
      } catch (_) {}
    }

    // 4. Prevent showing the same activity if it was recently shown (within 60 seconds)
    if (activityName != null) {
      final normalizedActivity = activityName.trim().toLowerCase();
      
      // Normalize synonyms to ensure bulletproof comparison
      String normKey = normalizedActivity;
      if (normKey.contains('p2p') || normKey.contains('meeting')) {
        normKey = 'p2p meeting';
      } else if (normKey.contains('testimonial')) {
        normKey = 'testimonial';
      } else if (normKey.contains('deal') || normKey.contains('business')) {
        normKey = 'business deal';
      } else if (normKey.contains('referral')) {
        normKey = 'referral';
      } else if (normKey.contains('profile')) {
        normKey = 'complete profile';
      } else if (normKey.contains('requirement')) {
        normKey = 'requirement';
      }

      if (!isManual) {
        final lastShown = _lastShownActivityTimes[normKey];
        if (lastShown != null && now.difference(lastShown) < const Duration(seconds: 60)) {
          return;
        }
      }
      _lastShownActivityTimes[normKey] = now;
    }

    _isShowing = true;
    _lastShownTime = now;

    // 5. Play the sound only after passing all duplicate checks
    await playSoundOnly();
    
    if (!context.mounted) {
      _isShowing = false;
      return;
    }

    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => CoinNotificationDialog(
        coinsEarned: coinsEarned,
        message: message,
        impactEarned: impactEarned,
        activityName: activityName,
      ),
    ).then((_) {
      _isShowing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasImpact = impactEarned != null && impactEarned! > 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 248),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColor.primary.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 30,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Styled close icon in top-right
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: AppColor.primary,
                    size: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            
            // Congratulations title
            Text(
              'Congratulations!',
              style: AppTypography.title.bold.withColor(AppColor.secondary).withSize(16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),

            // Congratulations body subtitle
            Text(
              'You have earned rewards',
              style: AppTypography.caption.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),

            // Activity Chip (if available)
            if (activityName != null && activityName!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColor.primary.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
                child: Text(
                  activityName!,
                  style: AppTypography.labelSmall.bold.withColor(AppColor.primary).withSize(10.5),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Rewards Display
            if (hasImpact) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Coins Box (Gold / Warm Accent)
                  Container(
                    width: 96,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber.shade50.withValues(alpha: 0.3),
                          Colors.amber.shade50.withValues(alpha: 0.1),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.shade200, width: 1),
                    ),
                    child: Column(
                      children: [
                        const CoinIcon(size: 22),
                        const SizedBox(height: 4),
                        Text(
                          '+$coinsEarned',
                          style: AppTypography.title.bold
                              .withColor(Colors.amber.shade800)
                              .withSize(15),
                        ),
                        Text(
                          'Coins',
                          style: AppTypography.captionSmall.semiBold.withColor(Colors.amber.shade900).withSize(10),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Impact Box (Green Brand Accent)
                  Container(
                    width: 96,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColor.primary.withValues(alpha: 0.05),
                          AppColor.primary.withValues(alpha: 0.01),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColor.primary.withValues(alpha: 0.2), width: 1),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.trending_up_rounded,
                          color: AppColor.primary,
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '+$impactEarned',
                          style: AppTypography.title.bold
                              .withColor(AppColor.primary)
                              .withSize(15),
                        ),
                        Text(
                          'Impact',
                          style: AppTypography.captionSmall.semiBold.withColor(AppColor.primary).withSize(10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Coins Only Centered Box
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.amber.shade50.withValues(alpha: 0.3),
                      Colors.amber.shade50.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber.shade200, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CoinIcon(size: 22),
                    const SizedBox(width: 8),
                    Text(
                      '+$coinsEarned',
                      style: AppTypography.headingMedium.bold
                          .withColor(Colors.amber.shade800)
                          .withSize(18),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Coins',
                      style: AppTypography.bodySmall.semiBold.withColor(Colors.amber.shade900).withSize(11),
                    ),
                  ],
                ),
              ),
            ],

            // Message (if different from default and not empty)
            if (message.isNotEmpty &&
                message != 'Coins Earned' &&
                message != 'Peers Global Coins' &&
                message != 'Fem Coins' &&
                message != 'Greenpreneur Coins') ...[
              const SizedBox(height: 12),
              Text(
                message,
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                ).withSize(11),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
