import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/mentor_submission.dart';

class MentorApplicationCard extends StatelessWidget {
  final MentorSubmission submission;

  const MentorApplicationCard({super.key, required this.submission});

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    try {
      return DateFormat('MMM d, y • h:mm a').format(dt);
    } catch (_) {
      return '—';
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
      case 'accepted':
        return AppColor.success;
      case 'rejected':
        return AppColor.error;
      case 'pending':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(submission.status);
    final fullName = submission.fullName;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  fullName.isNotEmpty ? fullName : 'Mentor Application',
                  style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
                ),
              ),
              if (submission.status != null && submission.status!.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    submission.status!.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColor.borderLight),
          const SizedBox(height: 12),
          _detailRow(Icons.location_on_outlined, submission.city),
          const SizedBox(height: 6),
          _detailRow(Icons.email_outlined, submission.email),
          if (submission.phone.isNotEmpty && submission.phone != '—') ...[
            const SizedBox(height: 6),
            _detailRow(Icons.phone_outlined, submission.phone),
          ],
          if (submission.linkedinProfile.isNotEmpty && submission.linkedinProfile != '—') ...[
            const SizedBox(height: 6),
            _detailRow(Icons.link_outlined, submission.linkedinProfile),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                _formatDate(submission.createdAt),
                style: AppTypography.caption.withColor(AppColor.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColor.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.withColor(AppColor.textPrimary),
          ),
        ),
      ],
    );
  }
}
