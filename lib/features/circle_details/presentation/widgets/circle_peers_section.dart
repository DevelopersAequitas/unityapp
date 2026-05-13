import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';
import '../../../circles/presentation/screens/circle_members_screen.dart';
import 'circle_member_row.dart';

class CirclePeersSection extends StatelessWidget {
  final CircleDetailsEntity circle;
  final List<CircleMemberEntity> members;
  final double avatarSize;

  const CirclePeersSection({
    super.key,
    required this.circle,
    required this.members,
    required this.avatarSize,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Circle Peers (${circle.memberCount})',
              style: AppTypography.title.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColor.textHeading,
              ),
            ),
            TextButton(
              onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CircleMembersScreen(
                        circleId: circle.id,
                        isJoined: circle.isJoined,
                      ),
                    ),
                  );
              },
              child: Text(
                'See all',
                style: AppTypography.label.copyWith(color: AppColor.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (members.isNotEmpty)
          CircleMembersAvatarRow(
            circleId: circle.id,
            members: members,
            totalCount: circle.memberCount,
            isJoined: circle.isJoined,
            avatarSize: avatarSize,
          ),
      ],
    );
  }
}
