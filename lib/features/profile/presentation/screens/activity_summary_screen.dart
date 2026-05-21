import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';

class ActivitySummaryScreen extends StatelessWidget {
  final ActivitySummaryEntity summary;
  final String displayName;

  const ActivitySummaryScreen({
    super.key,
    required this.summary,
    required this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    final activeItems = summary.activities.where((a) => a.count > 0).toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final notStartedItems = summary.activities
        .where((a) => a.count == 0)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: SharedAppBar(
        titleText: 'Activity Summary',
        isTransparent: true,
        useRoundedCorners: false,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.info_outline_rounded,
              color: AppColor.textPrimary,
            ),
            onPressed: () => _showCountsDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Total count card ──────────────────────────────────────
            _TotalCard(summary: summary),
            const SizedBox(height: 20),

            // ── Active activities ─────────────────────────────────────
            if (activeItems.isNotEmpty) ...[
              _SectionHeader(title: 'Active', count: activeItems.length),
              const SizedBox(height: 10),
              ...activeItems.map(
                (a) => _ActivityRow(activity: a, isActive: true),
              ),
              const SizedBox(height: 20),
            ],

            // ── Not started ───────────────────────────────────────────
            if (notStartedItems.isNotEmpty) ...[
              _SectionHeader(
                title: 'Not Started Yet',
                count: notStartedItems.length,
              ),
              const SizedBox(height: 10),
              ...notStartedItems.map(
                (a) => _ActivityRow(activity: a, isActive: false),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCountsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColor.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Activity Breakdown',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: const Icon(
                      Icons.close_rounded,
                      color: AppColor.textSecondary,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${summary.totalActivityCount} activities',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColor.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 8),

              // Activity rows
              ...summary.activities.map((activity) {
                final isActive = activity.count > 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColor.primary
                              : AppColor.textSecondary.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          activity.label,
                          style: TextStyle(
                            fontSize: 14,
                            color: isActive
                                ? AppColor.textPrimary
                                : AppColor.textSecondary,
                            fontWeight: isActive
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColor.primary.withValues(alpha: 0.10)
                              : const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${activity.count}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isActive
                                ? AppColor.primary
                                : AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Total count card
// ─────────────────────────────────────────────────────────────────────────────
class _TotalCard extends StatelessWidget {
  final ActivitySummaryEntity summary;

  const _TotalCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColor.primary.withValues(alpha: 0.12),
            AppColor.primary.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Iconsax.activity,
              color: AppColor.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${summary.totalActivityCount}',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: AppColor.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Total Activities',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${summary.activities.where((a) => a.count > 0).length} active',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColor.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.activities.where((a) => a.count == 0).length} not started',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColor.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColor.primary,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single activity row
// ─────────────────────────────────────────────────────────────────────────────
class _ActivityRow extends StatelessWidget {
  final ActivityItemEntity activity;
  final bool isActive;

  const _ActivityRow({required this.activity, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? AppColor.primary.withValues(alpha: 0.12)
              : const Color(0xFFEEEEEE),
        ),
      ),
      child: Row(
        children: [
          // Dot indicator
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? AppColor.primary
                  : AppColor.textSecondary.withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(width: 12),
          // Label
          Expanded(
            child: Text(
              activity.label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? AppColor.textPrimary : AppColor.textSecondary,
              ),
            ),
          ),
          // Count badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColor.primary.withValues(alpha: 0.10)
                  : const Color(0xFFF2F2F2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${activity.count}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isActive ? AppColor.primary : AppColor.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
