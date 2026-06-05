import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class SubmissionCard extends StatelessWidget {
  final LeadershipFormSubmission submission;
  const SubmissionCard({super.key, required this.submission});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDate(submission.submittedAt),
                  style: AppTypography.captionSmall.withColor(
                    AppColor.textSecondary,
                  ),
                ),
                _StatusBadge(status: submission.status),
              ],
            ),
            const SizedBox(height: 12),
            Text(_getSummary(), style: AppTypography.bodyMedium.semiBold),
            const SizedBox(height: 4),
            Text(
              'Roles: ${submission.leadershipRoles.join(", ")}',
              style: AppTypography.captionSmall,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) => DateFormat('MMM d, y • h:mm a').format(dt);

  String _getSummary() {
    if (submission.applyingFor == 'referring_friend') {
      return 'Referring: ${submission.referredName ?? "—"}';
    }
    return 'Leadership Interest';
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTypography.captionSmall.semiBold.withColor(AppColor.primary),
      ),
    );
  }
}
