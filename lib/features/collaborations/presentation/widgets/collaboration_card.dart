import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/collaboration.dart';

class CollaborationCard extends StatelessWidget {
  final Collaboration collaboration;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;

  const CollaborationCard({
    super.key,
    required this.collaboration,
    this.onTap,
    this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.divider.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildUserAvatar(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          collaboration.title,
                          style: AppTypography.titleSmall.bold,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Posted by ${collaboration.user.name}',
                          style: AppTypography.captionSmall.withColor(
                            AppColor.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                collaboration.description,
                style: AppTypography.bodyMedium.withColor(
                  AppColor.textSecondary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              _buildInfoRow(),
              if (collaboration.isIncomplete && onAccept != null) ...[
                const SizedBox(height: 16),
                _buildAcceptButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColor.primary.withValues(alpha: 0.1),
        image: collaboration.user.profilePhotoUrl != null
            ? DecorationImage(
                image: NetworkImage(collaboration.user.profilePhotoUrl!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: collaboration.user.profilePhotoUrl == null
          ? const Icon(Icons.person, color: AppColor.primary)
          : null,
    );
  }

  Widget _buildStatusBadge() {
    final isCompleted = collaboration.isCompleted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppColor.success.withValues(alpha: 0.1)
            : AppColor.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        collaboration.completionStatus.toUpperCase(),
        style: AppTypography.labelSmall.bold.withColor(
          isCompleted ? AppColor.success : AppColor.info,
        ),
      ),
    );
  }

  Widget _buildInfoRow() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _buildIconInfo(
          Icons.category_outlined,
          collaboration.collaborationType.label,
        ),
        _buildIconInfo(
          Icons.business_center_outlined,
          collaboration.industry?.label ?? 'N/A',
        ),
        _buildIconInfo(Icons.location_on_outlined, collaboration.user.city),
        _buildIconInfo(
          Icons.access_time,
          '${collaboration.postedDaysAgo.toInt()}d ago',
        ),
      ],
    );
  }

  Widget _buildIconInfo(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColor.textTertiary),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
        ),
      ],
    );
  }

  Widget _buildAcceptButton() {
    return SizedBox(
      width: double.infinity,
      child: PrimaryPillButton(
        // isAnimated: true,
        onPressed: onAccept,
        label: 'Accept',
      ),
    );
  }
}
