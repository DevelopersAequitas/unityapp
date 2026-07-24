import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/services/app_navigation_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';

class HomeConnectionsSection extends StatelessWidget {
  final UserProfile? profile;

  const HomeConnectionsSection({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MyCirclesBloc, MyCirclesState>(
      builder: (context, state) {
        final circles = state is MyCirclesLoaded ? state.circles : [];
        String location = profile?.location ?? profile?.city ?? '';
        if (location.isEmpty) {
          final profileState = context.read<ProfileBloc>().state;
          if (profileState is ProfileSuccess) {
            location =
                profileState.profile.location ??
                profileState.profile.city ??
                '';
          }
        }

        return Column(
          children: [
            const SizedBox(height: 0),
            // Centered Header with divider lines
            Row(
              children: [
                const Expanded(
                  child: Divider(
                    indent: 16,
                    endIndent: 12,
                    color: Color(0xFFE2E8F0),
                    thickness: 1,
                  ),
                ),
                Text(
                  'My Connections',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const Expanded(
                  child: Divider(
                    indent: 12,
                    endIndent: 16,
                    color: Color(0xFFE2E8F0),
                    thickness: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Two cards side-by-side
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildConnectionCard(
                      context,
                      badgeText: 'Circle Directory',
                      title: circles.length == 1
                          ? circles.first.name
                          : circles.length > 1
                          ? 'My Circles'
                          : 'Explore Circles',
                      subtitle: circles.length == 1
                          ? '${circles.first.memberCount} Members'
                          : circles.length > 1
                          ? 'View your ${circles.length} circles'
                          : 'Tap to join a circle',
                      backgroundColor: AppColor.primary,
                      onTap: () {
                        if (circles.length == 1) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CircleDetailsScreen(circle: circles.first),
                            ),
                          );
                        } else if (circles.length > 1) {
                          AppNavigationService.instance.switchTab(
                            3,
                            circlesSubTab: 0,
                          );
                        } else {
                          AppNavigationService.instance.switchTab(
                            3,
                            circlesSubTab: 1,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildConnectionCard(
                      context,
                      badgeText: 'District Directory',
                      title: location.isNotEmpty ? location : 'District',
                      subtitle: 'Search peers near you',
                      backgroundColor: const Color(0xFF0FAD91),
                      onTap: () {
                        if (location.isNotEmpty) {
                          AppNavigationService.instance.switchTab(
                            1,
                            searchQuery: location,
                          );
                        } else {
                          _showNoCityDialog(context);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  void _showNoCityDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 8,
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0FAD91).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Iconsax.location,
                    color: Color(0xFF0FAD91),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'No City Added',
                  style: AppTypography.headingMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'Please add your city to search and explore peers in your district directory.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(
                          'Cancel',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0FAD91),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _openAddCityFlow(context);
                        },
                        child: Text(
                          'Add City',
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openAddCityFlow(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(isOwnProfile: true),
      ),
    );
  }

  Widget _buildConnectionCard(
    BuildContext context, {
    required String badgeText,
    required String title,
    required String subtitle,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Icon(Icons.north_east, color: Colors.white, size: 16),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
