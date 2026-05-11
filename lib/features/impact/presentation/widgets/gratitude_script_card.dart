import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class GratitudeScriptCard extends StatelessWidget {
  final ImpactScriptData data;
  final String oneWord;
  final String nextMonthGoal;
  final bool isGenerating;

  const GratitudeScriptCard({
    super.key,
    required this.data,
    required this.oneWord,
    required this.nextMonthGoal,
    this.isGenerating = false,
  });

  @override
  Widget build(BuildContext context) {
    final user = data.user;
    final summary = data.summary;
    final dateStr = DateFormat('MMMM dd, yyyy').format(DateTime.now());

    // Get accomplishments directly from API data without custom mapping
    final List<String> accomplishments = [];
    for (var item in data.script.checklistItems) {
      if (item.isAvailable) {
        if (item.relatedItems.isNotEmpty) {
          for (var ri in item.relatedItems) {
            if (ri.displayText != null && ri.displayText!.isNotEmpty) {
              accomplishments.add(ri.displayText!);
            }
          }
        } else if (item.displayText.isNotEmpty) {
          accomplishments.add(item.displayText);
        }
      }
    }

    final businessPeers = data.checklistItems
        .where(
          (item) => item.key.contains('business') || item.key.contains('deal'),
        )
        .expand((item) => item.relatedItems)
        .map((ri) => ri.peerName)
        .whereType<String>()
        .toSet()
        .join(", ");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: AppColor.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'GRATITUDE SCRIPT',
                style: AppTypography.bodySmall.bold.copyWith(
                  color: AppColor.primary,
                  letterSpacing: 2.0,
                ),
              ),
              Text(
                dateStr,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            'Hello Peers,',
            style: AppTypography.h3.bold.withColor(AppColor.textHeading),
          ),
          const SizedBox(height: 24),
          RichText(
            text: TextSpan(
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textPrimary,
                height: 1.8,
              ),
              children: [
                const TextSpan(text: 'My name is '),
                TextSpan(
                  text: user.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: '. I run ${user.businessName ?? 'my business'}.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'This month I impacted ${summary.monthlyLivesImpacted} lives through Peers Global.',
            style: AppTypography.bodyLarge.copyWith(
              height: 1.8,
              color: AppColor.textPrimary,
            ),
          ),
          if (accomplishments.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...accomplishments.map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColor.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        text,
                        style: AppTypography.bodyLarge.copyWith(height: 1.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (summary.monthlyBusinessDone > 0) ...[
            const SizedBox(height: 16),
            Text(
              'I also did business worth ${NumberFormat.currency(symbol: "\$", decimalDigits: 2).format(summary.monthlyBusinessDone)}${businessPeers.isNotEmpty ? ' with $businessPeers' : ''} this month.',
              style: AppTypography.bodyLarge.copyWith(
                height: 1.8,
                color: AppColor.textPrimary,
              ),
            ),
          ],
          if (oneWord.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'One word for my month is— $oneWord.',
              style: AppTypography.bodyLarge.bold.copyWith(
                height: 1.8,
                color: AppColor.textPrimary,
              ),
            ),
          ],
          if (nextMonthGoal.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'My goal for next month is— $nextMonthGoal.',
              style: AppTypography.bodyLarge.copyWith(
                height: 1.8,
                color: AppColor.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 48),
          Text(
            'Thank you Peers Global',
            style: AppTypography.title.bold.copyWith(color: AppColor.primary),
          ),
          const SizedBox(height: 8),
          Text(
            user.displayName,
            style: AppTypography.h4.bold.withColor(AppColor.textHeading),
          ),
        ],
      ),
    );
  }
}
