import 'package:flutter/material.dart';
import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class CircleMemberTile extends StatelessWidget {
  final CircleMemberEntity member;
  final VoidCallback? onTap;

  const CircleMemberTile({super.key, required this.member, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserStatusAvatar(
              userId: member.id,
              avatarUrl: member.avatar,
              userName: member.name,
              size: 52,
              showRank: false,
              backgroundColor: AppColor.primary,
              initialsTextColor: AppColor.background,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name.toUpperCase(),
                    style: AppTypography.bodyMedium.semiBold.copyWith(
                      color: AppColor.textPrimary,
                      letterSpacing: 0.5,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // const SizedBox(height: 2),
                  if (member.companyName != null &&
                      member.companyName!.isNotEmpty)
                    _buildIconRow(
                      Icons.business_center_outlined,
                      member.companyName!,
                      fontWeight: FontWeight.w500,
                    ),
                  if (member.designation != null &&
                      member.designation!.isNotEmpty)
                    _buildIconRow(Icons.work_outline, member.designation!),
                  if (member.category != null && member.category!.isNotEmpty)
                    _buildIconRow(Icons.category_outlined, member.category!),
                  if (member.city != null && member.city!.isNotEmpty)
                    _buildIconRow(Icons.location_on_outlined, member.city!),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Icon(
                Icons.chevron_right,
                color: AppColor.textTertiary,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconRow(IconData icon, String text, {FontWeight? fontWeight}) {
    return Padding(
      padding: const EdgeInsets.only(top: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 13, color: AppColor.textBody),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.captionSmall.copyWith(
                color: AppColor.textBody,
                fontSize: 13,
                fontWeight: fontWeight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
