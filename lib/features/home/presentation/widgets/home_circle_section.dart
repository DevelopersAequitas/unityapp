import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class HomeCircleSection extends StatelessWidget {
  final UserProfile? profile;

  const HomeCircleSection({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MyCirclesBloc, MyCirclesState>(
      builder: (context, state) {
        final List<CircleModel> circles = [];
        if (state is MyCirclesLoaded) {
          circles.addAll(state.circles);
        }

        return Container(
          height: 110,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: circles.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildYourStory(context);
              }
              final circle = circles[index - 1];
              return _buildCircleItem(context, circle);
            },
          ),
        );
      },
    );
  }

  Widget _buildYourStory(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            Stack(
              children: [
                UserStatusAvatar(
                  userId: profile?.id ?? '',
                  avatarUrl: profile?.avatar ?? '',
                  userName: profile?.fullName ?? 'User',
                  size: 68,
                  showRank: false,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColor.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 68,
              child: Text(
                'Your Story',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleItem(BuildContext context, CircleModel circle) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CircleDetailsScreen(circle: circle),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: AnimatedRankAvatar(
                avatarUrl: circle.icon,
                userName: circle.name,
                size: 58,
                showRank: false,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 68,
              child: Text(
                circle.name,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
