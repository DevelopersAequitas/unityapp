import 'package:flutter/material.dart';
import 'package:unity/features/highlights/domain/entities/entrepreneur_certification_result_entity.dart';
import 'package:unity/features/highlights/presentation/widgets/certificate_viewer_dialog.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class EntrepreneurResultDialog extends StatelessWidget {
  final EntrepreneurCertificationResultEntity result;
  final VoidCallback onDismiss;

  const EntrepreneurResultDialog({
    super.key,
    required this.result,
    required this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    required EntrepreneurCertificationResultEntity result,
    required VoidCallback onDismiss,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => EntrepreneurResultDialog(
        result: result,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tier = result.certificationTier ?? 'Submitted';
    final score = result.totalScore?.toString();
    final pct = result.percentage != null ? '${result.percentage}%' : null;
    final certificateUrl = result.certificateUrl;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: AppColor.cardBackground,
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.verified_rounded,
                color: AppColor.primary, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Submission Complete!',
              style: AppTypography.body.bold.withColor(AppColor.textHeading),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _badge('TIER', tier, AppColor.primary),
                ),
                if (score != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _badge('SCORE', score, AppColor.success),
                  ),
                ],
                if (pct != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _badge('ACCURACY', pct, AppColor.primary),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _infoRow('Applicant', result.fullName),
            if (result.businessName.isNotEmpty)
              _infoRow('Business', result.businessName),
            _infoRow('Email', result.email),
            _infoRow('Contact', result.contactNo),
            const SizedBox(height: 16),
            if (certificateUrl != null && certificateUrl.isNotEmpty) ...[
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  CertificateViewerDialog.show(
                    context,
                    certificateUrl: certificateUrl,
                    title: 'Entrepreneur Certificate',
                    subtitle: result.businessName.isNotEmpty
                        ? '${result.fullName} - ${result.businessName}'
                        : result.fullName,
                  );
                  onDismiss();
                },
                icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                label: Text('View Certificate',
                    style: AppTypography.body.semiBold),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            PrimaryPillButton(
              label: 'Done',
              onPressed: () {
                Navigator.pop(context);
                onDismiss();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.captionSmall.semiBold
                .withColor(AppColor.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.caption.bold.withColor(color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String val) {
    if (val.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              val,
              style: AppTypography.body.semiBold
                  .withColor(AppColor.textHeading),
            ),
          ),
        ],
      ),
    );
  }
}
