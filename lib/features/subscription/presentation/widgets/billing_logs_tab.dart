import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class BillingLogsTab extends StatelessWidget {
  final List<SubscriptionHistory>? history;
  final bool isLoading;

  const BillingLogsTab({
    super.key,
    required this.history,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && (history == null || history!.isEmpty)) {
      return const Center(child: CircularProgressIndicator());
    }

    final list = history;
    if (list == null || list.isEmpty) {
      return Center(
        child: Text(
          'No invoices found.',
          style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = list[index];
        final dateFormat = DateFormat('MMM d, yyyy');

        final purchaseDate = item.paidAt != null
            ? dateFormat.format(item.paidAt!)
            : (item.invoiceDate ?? (item.startsAt != null ? dateFormat.format(item.startsAt!) : 'N/A'));

        String validityStr = '';
        if (item.invoiceNumber != null && item.invoiceNumber!.isNotEmpty) {
          validityStr = 'Invoice: ${item.invoiceNumber}';
        } else if (item.startsAt != null && item.endsAt != null) {
          validityStr =
              'Valid: ${dateFormat.format(item.startsAt!)} - ${dateFormat.format(item.endsAt!)}';
        } else if (item.status.isNotEmpty) {
          validityStr = 'Status: ${item.status.toUpperCase()}';
        }

        final amountStr = item.totalAmount != null
            ? '₹${item.totalAmount!.toStringAsFixed(0)}'
            : '';

        return _buildHistoryLogItem(
          context,
          item: item,
          planName: item.planName,
          purchaseDate: purchaseDate,
          validityStr: validityStr,
          amountStr: amountStr,
          isCircle: item.isCirclePayment,
        );
      },
    );
  }

  Widget _buildHistoryLogItem(
    BuildContext context, {
    required SubscriptionHistory item,
    required String planName,
    required String purchaseDate,
    required String validityStr,
    required String amountStr,
    bool isCircle = false,
  }) {
    final downloadUrl = item.downloadUrl;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCircle
                      ? Colors.purple.shade50
                      : AppColor.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCircle ? Icons.groups_rounded : Icons.receipt_long_rounded,
                  size: 24,
                  color: isCircle ? Colors.purple : AppColor.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            planName,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColor.textHeading,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (amountStr.isNotEmpty)
                          Text(
                            amountStr,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: item.paymentStatus.toLowerCase() == 'success' || item.paymentStatus.toLowerCase() == 'paid'
                                ? Colors.green.shade50
                                : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.paymentStatus.isNotEmpty ? item.paymentStatus.toUpperCase() : 'PLAN',
                            style: AppTypography.caption.copyWith(
                              color: item.paymentStatus.toLowerCase() == 'success' || item.paymentStatus.toLowerCase() == 'paid'
                                  ? Colors.green.shade700
                                  : Colors.blue.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$validityStr • $purchaseDate',
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (downloadUrl != null && downloadUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(downloadUrl);
                  if (uri != null && await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else if (context.mounted) {
                    AppSnackBar.showError(context, 'Unable to open invoice download page.');
                  }
                },
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('View / Download Invoice'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColor.primary,
                  textStyle: AppTypography.caption.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
