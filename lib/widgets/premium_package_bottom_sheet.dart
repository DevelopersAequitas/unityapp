import 'package:flutter/material.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/circle_service.dart';

class PremiumPackageBottomSheet extends StatelessWidget {
  final CirclePackage package;
  /// When false, this sheet only shows the plan details and
  /// does not expose the "Proceed to Secure Payment" action.
  final bool enableCheckout;
  final VoidCallback? onCheckoutLaunched;

  const PremiumPackageBottomSheet({
    super.key,
    required this.package,
    this.enableCheckout = true,
    this.onCheckoutLaunched,
  });

  @override
  Widget build(BuildContext context) {
    final double parsedAmount = double.tryParse(package.amount) ?? 0.0;
    // Format amount: e.g. 7500 -> 7,500. Uses standard currency formatting.
    // If currency is INR, show ₹ instead of INR string. 
    final currencySymbol = package.currency.toUpperCase() == 'INR' ? '₹' : '${package.currency} ';
    final formattedAmount = NumberFormat.currency(
      symbol: currencySymbol,
      decimalDigits: parsedAmount == parsedAmount.truncateToDouble() ? 0 : 2,
    ).format(parsedAmount);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Center Drag Handle
            Center(
              child: Container(
                width: 48,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            
            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.workspace_premium_rounded, color: AppColor.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Premium Access',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        package.circleName,
                        style: AppTypography.h3.copyWith(
                          color: AppColor.textHeading,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            // Details Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColor.backgroundLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Plan Name', package.addonName),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1, color: AppColor.borderLight),
                  ),
                  _buildDetailRow('Duration', '${package.durationMonths} Months'),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1, color: AppColor.borderLight),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Amount',
                        style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                      ),
                      Text(
                        formattedAmount,
                        style: AppTypography.h3.copyWith(color: AppColor.primary, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            if (enableCheckout) ...[
              // Action Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final scaffoldMsg = ScaffoldMessenger.of(context);

                  // Refresh membership status just-in-time from server if possible
                  await AccessControlService.refreshFromServerIfPossible();

                  if (AccessControlService.isFreePeer) {
                    // Free user must upgrade to Global Peer Pro (1 Year) first
                    if (!context.mounted) return;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text(
                          'Pro Membership Required',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        content: const Text(
                          'Before paying circle fee, you should become a Global Peer Pro (1 Year) member first.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              navigator.pop(); // close bottom sheet
                              Navigator.push(
                                ctx,
                                SubscriptionScreen.route(hideMonthlyPlans: true),
                              );
                            },
                            child: const Text('Upgrade to Pro'),
                          ),
                        ],
                      ),
                    );
                    return;
                  }

                  if (!context.mounted) return;

                  // Show elegant loader
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                      ),
                    ),
                  );

                  final circleService = CircleService();
                  final checkoutUrl = await circleService.createCircleCheckoutUrl(package.circleId);

                  // Dismiss loader
                  navigator.pop();

                  if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
                    // Dismiss the bottom sheet itself on success
                    navigator.pop(); 

                    try {
                      final uri = Uri.parse(checkoutUrl);

                      final canOpen = await canLaunchUrl(uri);
                      if (!canOpen) {
                        scaffoldMsg.showSnackBar(
                          const SnackBar(
                            content: Text('No app available to open payment link. Please check your browser settings.'),
                          ),
                        );
                        return;
                      }

                      final launched = await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );

                      if (launched) {
                        onCheckoutLaunched?.call();
                      } else {
                        scaffoldMsg.showSnackBar(
                          const SnackBar(
                            content: Text('Could not launch payment gateway. Please try again.'),
                          ),
                        );
                      }
                    } catch (e) {
                      scaffoldMsg.showSnackBar(
                        const SnackBar(content: Text('Invalid payment link received. Please try again later.')),
                      );
                    }
                  } else {
                    scaffoldMsg.showSnackBar(
                      const SnackBar(content: Text('Failed to initialize payment checkout. Please try again later.')),
                    );
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Proceed to Secure Payment',
                      style: AppTypography.label.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
            ],
            
            // Footer Trust Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_rounded, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text(
                  'Payments are secure and encrypted',
                  style: AppTypography.captionSmall.copyWith(color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColor.textHeading),
        ),
      ],
    );
  }
}
