import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/widgets/profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/profile_stats.dart';
import 'package:unity/features/profile/presentation/widgets/profile_info_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_completion_banner.dart';
import 'package:unity/features/profile/presentation/widgets/profile_posts_grid.dart';
import 'package:unity/features/profile/presentation/widgets/profile_shimmer.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/screen/edit_profile_screen.dart';
import 'package:unity/screen/post_detail_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/screen/invoice_list_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwnProfile;
  final String? userId; // Added to support navigating by ID
  final ProfileEntity? userProfile;
  final VoidCallback? onConnectionStatusChanged; // Callback for status changes

  const ProfileScreen({
    super.key,
    this.isOwnProfile = true,
    this.userId,
    this.userProfile,
    this.onConnectionStatusChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  static const double _kHorizontalPadding = 20.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<ProfileBloc>().add(
      LoadProfileEvent(
        isOwnProfile: widget.isOwnProfile,
        userId: widget.userId,
        providedProfile: widget.userProfile,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && widget.isOwnProfile) {
      context.read<ProfileBloc>().add(const RefreshMembershipEvent());
    }
  }

  double _scaleFor(double val) {
    if (!mounted) return val;
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 600) return val * 1.25;
    if (w >= 400) return val;
    return val * 0.85;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: SharedAppBar(
        titleText: 'Profile',
        canShowBack: true,
        actions: [
          if (widget.isOwnProfile)
            IconButton(
              icon: Icon(Icons.edit_outlined, color: AppColor.textPrimary),
              onPressed: () =>
                  context.read<ProfileBloc>().state is ProfileSuccess
                  ? _onEditProfile(
                      (context.read<ProfileBloc>().state as ProfileSuccess)
                          .profile,
                    )
                  : null,
            ),
          IconButton(
            icon: Icon(Icons.more_vert, color: AppColor.textPrimary),
            onPressed: () {
              if (context.read<ProfileBloc>().state is! ProfileSuccess) return;
              final profile = (context.read<ProfileBloc>().state as ProfileSuccess).profile;

              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (context) {
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.isOwnProfile) ...[
                            ListTile(
                              leading: Icon(Icons.receipt_long_outlined, color: AppColor.textPrimary),
                              title: const Text('My Invoices'),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const InvoiceListScreen(),
                                  ),
                                );
                              },
                            ),
                            ListTile(
                              leading: Icon(Icons.block_outlined, color: AppColor.textPrimary),
                              title: const Text('Blocked Users'),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const BlockedUsersScreen(),
                                  ),
                                );
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.logout, color: Colors.redAccent),
                              title: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
                              focusColor: Colors.red.shade50,
                              onTap: () {
                                Navigator.pop(context);
                                DialogUtils.showLogoutDialog(context);
                              },
                            ),
                          ],
                          if (!widget.isOwnProfile) ...[
                            ListTile(
                              leading: Icon(Icons.share_outlined, color: AppColor.textPrimary),
                              title: const Text('Share Profile'),
                              onTap: () {
                                Navigator.pop(context);
                                Share.share(
                                  'Check out ${profile.fullName}\'s profile on Peers Unity: https://peersunity.com/profile/${profile.id}',
                                );
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.report_outlined, color: Colors.redAccent),
                              title: const Text('Report User', style: TextStyle(color: Colors.redAccent)),
                              focusColor: Colors.red.shade50,
                              onTap: () {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('User reported successfully')),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileError) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (context, state) {
          if (state is ProfileLoading) {
            return ProfileShimmer(scaleFor: _scaleFor);
          }

          if (state is ProfileSuccess) {
            return _buildProfileContent(state);
          }

          return const Center(child: Text('Something went wrong'));
        },
      ),
    );
  }

  Widget _buildProfileContent(ProfileSuccess state) {
    final profile = state.profile;

    return RefreshIndicator(
      onRefresh: () async {
        context.read<ProfileBloc>().add(
          LoadProfileEvent(
            isOwnProfile: widget.isOwnProfile,
            providedProfile: widget.isOwnProfile ? null : profile,
          ),
        );
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileHeader(
                  coverUrl: profile.coverPhotoId,
                  avatarUrl: profile.avatar,
                  fullName: profile.fullName,
                  completionPercentage: profile.completionPercentage,
                  medalRank: profile.medalRank,
                  horizontalPadding: _kHorizontalPadding,
                  scaleFor: _scaleFor,
                )
                .animate()
                .fade(duration: 500.ms)
                .slideY(begin: 0.2, end: 0, duration: 500.ms),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _kHorizontalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    [
                          SizedBox(height: _scaleFor(16)),
                          ProfileInfoSection(
                            profile: profile,
                            scaleFor: _scaleFor,
                          ),
                          SizedBox(height: _scaleFor(24)),
                          ProfileStats(
                            posts: profile.posts,
                            connections: state.totalConnections,
                            badges: profile.badges,
                            scaleFor: _scaleFor,
                            isLoadingConnections: state.isLoadingConnections,
                          ),
                          if (widget.isOwnProfile &&
                              profile.completionPercentage < 100) ...[
                            SizedBox(height: _scaleFor(24)),
                            ProfileCompletionBanner(
                              completionPercentage:
                                  profile.completionPercentage,
                              scaleFor: _scaleFor,
                              onCompletePressed: () => _onEditProfile(profile),
                            ),
                          ],
                          if (widget.isOwnProfile) ...[
                            SizedBox(height: _scaleFor(24)),
                            _buildReferralSection(
                              state.referralCode ?? profile.referralCode,
                            ),
                          ],
                          SizedBox(height: _scaleFor(24)),
                          _buildMembershipRow(profile),
                          if (!widget.isOwnProfile) ...[
                            SizedBox(height: _scaleFor(24)),
                            _buildConnectionButtons(profile),
                          ],
                          SizedBox(height: _scaleFor(32)),
                          Text(
                            'Posts',
                            style: TextStyle(
                              fontSize: _scaleFor(18),
                              fontWeight: FontWeight.w800,
                              color: AppColor.textHeading,
                            ),
                          ),
                          SizedBox(height: _scaleFor(16)),
                          ProfilePostsGrid(
                            posts: state.posts,
                            isLoading: state.isLoadingPosts,
                            scaleFor: _scaleFor,
                            onPostTap: (post) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      PostDetailScreen(post: post),
                                ),
                              );
                            },
                          ),
                          SizedBox(height: _scaleFor(40)),
                        ]
                        .animate(interval: 50.ms)
                        .fade(duration: 500.ms)
                        .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionButtons(ProfileEntity profile) {
    // For now, simple placeholders. In a full implementation,
    // this would check connection status (connected, pending, none).
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              // Handle connect tap
            },
            icon: const Icon(Icons.person_add_outlined, size: 20),
            label: const Text('Connect'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: _scaleFor(12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_scaleFor(12)),
              ),
            ),
          ),
        ),
        SizedBox(width: _scaleFor(12)),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              // Handle message tap
            },
            icon: const Icon(Icons.mail_outline, size: 20),
            label: const Text('Message'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColor.primary,
              side: BorderSide(color: AppColor.primary),
              padding: EdgeInsets.symmetric(vertical: _scaleFor(12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_scaleFor(12)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _onEditProfile(ProfileEntity profile) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: UserProfile(
            id: profile.id,
            fullName: profile.fullName,
            username: profile.username,
            bio: profile.bio,
            avatar: profile.avatar,
            posts: profile.posts,
            connections: profile.connections,
            badges: profile.badges,
          ),
        ),
      ),
    );
    if (result == true) {
      context.read<ProfileBloc>().add(
        const LoadProfileEvent(isOwnProfile: true),
      );
    }
  }

  Widget _buildReferralSection(String? referralCode) {
    return Container(
      padding: EdgeInsets.all(_scaleFor(16)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primary, AppColor.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(_scaleFor(16)),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.share_outlined,
                size: _scaleFor(20),
                color: Colors.white.withOpacity(0.9),
              ),
              SizedBox(width: _scaleFor(8)),
              Text(
                'Referral Code',
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: _scaleFor(12)),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: _scaleFor(16),
                    vertical: _scaleFor(12),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(_scaleFor(12)),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: referralCode == null
                      ? Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: _scaleFor(12)),
                            Text(
                              'Fetching...',
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          referralCode,
                          style: AppTypography.titleSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                ),
              ),
              SizedBox(width: _scaleFor(12)),
              _buildIconButton(Icons.copy_outlined, () {
                if (referralCode != null) {
                  Clipboard.setData(ClipboardData(text: referralCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referral code copied!')),
                  );
                }
              }),
              SizedBox(width: _scaleFor(12)),
              _buildIconButton(Icons.share_outlined, () {
                if (referralCode != null) {
                  Share.share(
                    'Join me on Peers Unity! Use my referral code: $referralCode\nhttps://peersunity.com',
                  );
                }
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: IconButton(
        icon: Icon(icon, size: _scaleFor(20), color: Colors.white),
        onPressed: onTap,
        padding: EdgeInsets.all(_scaleFor(8)),
        constraints: const BoxConstraints(),
      ),
    );
  }

  Widget _buildMembershipRow(ProfileEntity profile) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _scaleFor(16),
        vertical: _scaleFor(12),
      ),
      decoration: BoxDecoration(
        color: AppColor.backgroundDark,
        borderRadius: BorderRadius.circular(_scaleFor(12)),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: _scaleFor(20),
            color: AppColor.primary,
          ),
          SizedBox(width: _scaleFor(12)),
          RichText(
            text: TextSpan(
              style: AppTypography.bodySmall,
              children: [
                TextSpan(
                  text: 'Membership  |  ',
                  style: TextStyle(color: AppColor.textSecondary),
                ),
                TextSpan(
                  text: profile.membershipStatus ?? 'Only unity peer',
                  style: TextStyle(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
