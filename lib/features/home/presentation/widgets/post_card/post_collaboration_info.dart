import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class PostCollaborationInfo extends StatelessWidget {
  final PostModel post;
  final String? currentUserId;

  const PostCollaborationInfo({
    super.key,
    required this.post,
    this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    if (!post.tags.contains('collaboration') || post.acceptedBy == null) {
      return const SizedBox.shrink();
    }

    final acceptedBy = post.acceptedBy!;
    final isMe = currentUserId != null && acceptedBy.id == currentUserId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () {
          final cleanName = acceptedBy.name.toLowerCase().replaceAll(RegExp(r'\s+'), '');
          if (cleanName.contains('peersglobal')) {
            return;
          }
          if (isMe) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    MemberProfileScreen(memberId: acceptedBy.id),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColor.primary.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.handshake_outlined,
                  color: AppColor.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        text: 'Accepted by ',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                        children: [
                          TextSpan(
                            text: acceptedBy.name.toUpperCase(),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if ((acceptedBy.companyName != null &&
                            acceptedBy.companyName!.isNotEmpty) ||
                        (acceptedBy.city != null &&
                            acceptedBy.city!.isNotEmpty))
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          [
                            acceptedBy.companyName,
                            acceptedBy.city,
                          ].where((s) => s != null && s.isNotEmpty).join(' • '),
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary.withValues(
                              alpha: 0.7,
                            ),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: AppColor.primary.withValues(alpha: 0.5),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
