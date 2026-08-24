import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/referral.dart';

class ReferralCard extends StatelessWidget {
  final Referral referral;
  final VoidCallback? onUpdateStatus;
  final ValueChanged<String>? onAvatarTap;

  const ReferralCard({
    super.key,
    required this.referral,
    this.onUpdateStatus,
    this.onAvatarTap,
  });

  Color _getStatusColor(int? statusId) {
    switch (statusId) {
      case 1:
        return Colors.grey.shade600;
      case 2:
        return Colors.amber.shade700;
      case 3:
        return Colors.blue.shade600;
      case 4:
        return Colors.green.shade600;
      case 5:
        return Colors.teal.shade600;
      case 6:
        return Colors.red.shade600;
      case 7:
        return Colors.orange.shade700;
      case 8:
        return Colors.blueGrey.shade800;
      default:
        return AppColor.textSecondary;
    }
  }

  Widget _buildAvatar() {
    final photoUrl = referral.otherUserProfilePhotoUrl?.trim();
    final hasUrl = photoUrl != null && photoUrl.isNotEmpty && photoUrl != 'null';

    return GestureDetector(
      onTap: hasUrl ? () => onAvatarTap?.call(photoUrl) : null,
      child: Container(
        width: 48.0,
        height: 48.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4.0,
              offset: const Offset(0, 2.0),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.0),
        child: Container(
          width: 44.0,
          height: 44.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColor.primaryUltraLight,
          ),
          child: hasUrl
              ? ClipOval(
                  child: Image.network(
                    photoUrl,
                    width: 44.0,
                    height: 44.0,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(Icons.person, color: AppColor.buttonbackgroundcolor, size: 24.0),
                  ),
                )
              : Icon(Icons.person, color: AppColor.buttonbackgroundcolor, size: 24.0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(referral.otherUserName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.titleSmall),
                      const SizedBox(height: 6.0),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 20.0, color: AppColor.iconSecondary),
                          const SizedBox(width: 6.0),
                          Flexible(
                            child: Text(
                              referral.formattedReferralDate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14.0),
            Divider(height: 1, thickness: 1.0, color: Colors.grey.shade200),
            const SizedBox(height: 14.0),
            _infoRow(Icons.category_outlined, 'Referral Type', referral.referralTypeDisplay),
            if (referral.phone.isNotEmpty) _infoRow(Icons.phone_outlined, 'Phone', referral.phone),
            if (referral.email.isNotEmpty) _infoRow(Icons.email_outlined, 'Email', referral.email),
            if (referral.status != null && referral.status!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 22.0, color: AppColor.iconSecondary),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Status', style: AppTypography.labelSmall),
                          const SizedBox(height: 4.0),
                          Text(
                            referral.status!,
                            style: AppTypography.listTitle.semiBold.copyWith(
                              color: _getStatusColor(referral.statusId),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (!referral.isGiven) ...[
              const SizedBox(height: 8.0),
              Divider(height: 1, thickness: 1.0, color: Colors.grey.shade200),
              const SizedBox(height: 12.0),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  height: 38.0,
                  child: OutlinedButton(
                    onPressed: onUpdateStatus,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColor.buttonbackgroundcolor, width: 1.0),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                    ),
                    child: Text(
                      'Update Referral Status',
                      style: AppTypography.bodyMedium.semiBold.copyWith(color: AppColor.buttonbackgroundcolor),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22.0, color: AppColor.iconSecondary),
          const SizedBox(width: 10.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.labelSmall),
                const SizedBox(height: 4.0),
                Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.listTitle.semiBold),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
