import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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
          'No billing history found.',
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

        final purchaseDate = item.startsAt != null
            ? dateFormat.format(item.startsAt!)
            : 'Unknown';

        String validityStr = '';
        if (item.startsAt != null && item.endsAt != null) {
          validityStr =
              'Valid: ${dateFormat.format(item.startsAt!)} - ${dateFormat.format(item.endsAt!)}';
        } else if (item.status.isNotEmpty) {
          validityStr = 'Status: ${item.status.toUpperCase()}';
        }

        return _buildHistoryLogItem(
          item.planName,
          purchaseDate,
          validityStr,
          isCircle: item.isCirclePayment,
        );
      },
    );
  }

  Widget _buildHistoryLogItem(
    String planName,
    String purchaseDate,
    String validityStr, {
    bool isCircle = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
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
              isCircle ? Icons.groups_rounded : Icons.workspace_premium_rounded,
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
                    Text(
                      purchaseDate,
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textSecondary,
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
                        color: isCircle ? Colors.purple.shade50 : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isCircle ? 'Circle' : 'Plan',
                        style: AppTypography.caption.copyWith(
                          color: isCircle ? Colors.purple.shade700 : Colors.blue.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        validityStr,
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
    );
  }
}
