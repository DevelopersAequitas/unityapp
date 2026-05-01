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
import 'package:unity/features/profile/presentation/widgets/profile_referral_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_membership_row.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:unity/screen/post_detail_screen.dart';
import 'package:unity/screen/qr_share_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unity/widgets/profile_share_card.dart';

class ProfileScreen extends StatelessWidget {
  static const double _kHorizontalPadding = 20.0;
  final GlobalKey _shareKey = GlobalKey();

   ProfileScreen({super.key});

  double _scaleFor(BuildContext context, double val) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 600) return val * 1.25;
    if (w >= 400) return val;
    return val * 0.85;
  }

  @override
  Widget build(BuildContext context) {
    // Trigger initial load if needed
    final bloc = context.read<ProfileBloc>();
    if (bloc.state is ProfileInitial) {
      bloc.add(const LoadProfileEvent(isOwnProfile: true));
    }

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: SharedAppBar(
        titleText: 'Profile',
        canShowBack: true,
        actions: [
          IconButton(
            icon: Icon(Iconsax.scan_barcode, color: AppColor.textPrimary),
            onPressed: () {
              if (context.read<ProfileBloc>().state is! ProfileSuccess) return;
              final profile =
                  (context.read<ProfileBloc>().state as ProfileSuccess).profile;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QrShareScreen(
                    userId: profile.id,
                    userName: profile.fullName,
                    userAvatar: profile.avatar,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Iconsax.edit, color: AppColor.textPrimary),
            onPressed: () => context.read<ProfileBloc>().state is ProfileSuccess
                ? _onEditProfile(
                    context,
                    (context.read<ProfileBloc>().state as ProfileSuccess)
                        .profile,
                  )
                : null,
          ),
          IconButton(
            icon: Icon(Iconsax.more, color: AppColor.textPrimary),
            onPressed: () {
              if (context.read<ProfileBloc>().state is! ProfileSuccess) return;
              final state = context.read<ProfileBloc>().state as ProfileSuccess;
              final profile = state.profile;

              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (bottomSheetContext) {
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: Icon(
                              state.isDownloadingImage
                                  ? Icons.hourglass_empty
                                  : Iconsax.share,
                              color: AppColor.textPrimary,
                            ),
                            title: Text(
                              state.isDownloadingImage
                                  ? 'Preparing Card...'
                                  : 'Share Profile Card',
                            ),
                            onTap: state.isDownloadingImage
                                ? null
                                : () async {
                                    Navigator.pop(bottomSheetContext);
                                    await _downloadProfileImage(context, profile);
                                  },
                          ),
                          ListTile(
                            leading: Icon(
                              Iconsax.receipt_2,
                              color: AppColor.textPrimary,
                            ),
                            title: const Text('My Invoices'),
                            onTap: () {
                              Navigator.pop(bottomSheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const InvoiceListScreen(),
                                ),
                              );
                            },
                          ),
                          ListTile(
                            leading: Icon(
                              Iconsax.close_circle,
                              color: AppColor.textPrimary,
                            ),
                            title: const Text('Blocked Users'),
                            onTap: () {
                              Navigator.pop(bottomSheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const BlockedUsersScreen(),
                                ),
                              );
                            },
                          ),
                          ListTile(
                            leading: const Icon(
                              Iconsax.logout,
                              color: Colors.redAccent,
                            ),
                            title: const Text(
                              'Logout',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                            onTap: () {
                              Navigator.pop(bottomSheetContext);
                              DialogUtils.showLogoutDialog(context);
                            },
                          ),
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
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (context, state) {
          if (state is ProfileLoading) {
            return ProfileShimmer(scaleFor: (val) => _scaleFor(context, val));
          }

          if (state is ProfileSuccess) {
            return Stack(
              children: [
                // Hidden share card for image generation
                Positioned(
                  left: -9999, // Off-screen
                  child: RepaintBoundary(
                    key: _shareKey,
                    child: ProfileShareCard(profile: state.profile),
                  ),
                ),
                _buildProfileContent(context, state),
                if (state.isDownloadingImage)
                  Container(
                    color: Colors.black.withOpacity(0.3),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            );
          }

          return const Center(child: Text('Something went wrong'));
        },
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, ProfileSuccess state) {
    final profile = state.profile;

    return RefreshIndicator(
      onRefresh: () async {
        context.read<ProfileBloc>().add(
              const LoadProfileEvent(isOwnProfile: true),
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
              scaleFor: (val) => _scaleFor(context, val),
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
                children: [
                  SizedBox(height: _scaleFor(context, 16)),
                  ProfileInfoSection(
                    profile: profile,
                    scaleFor: (val) => _scaleFor(context, val),
                  ),
                  SizedBox(height: _scaleFor(context, 24)),
                  ProfileStats(
                    posts: profile.posts,
                    connections: state.totalConnections,
                    badges: profile.badges,
                    scaleFor: (val) => _scaleFor(context, val),
                    isLoadingConnections: state.isLoadingConnections,
                  ),
                  if (profile.completionPercentage < 100) ...[
                    SizedBox(height: _scaleFor(context, 24)),
                    ProfileCompletionBanner(
                      completionPercentage: profile.completionPercentage,
                      scaleFor: (val) => _scaleFor(context, val),
                      onCompletePressed: () => _onEditProfile(context, profile),
                    ),
                  ],
                  SizedBox(height: _scaleFor(context, 24)),
                  ProfileReferralSection(
                    referralCode: state.referralCode ?? profile.referralCode,
                    scaleFor: (val) => _scaleFor(context, val),
                  ),
                  SizedBox(height: _scaleFor(context, 24)),
                  ProfileMembershipRow(
                    profile: profile,
                    scaleFor: (val) => _scaleFor(context, val),
                  ),
                  SizedBox(height: _scaleFor(context, 32)),
                  Text(
                    'Posts',
                    style: TextStyle(
                      fontSize: _scaleFor(context, 18),
                      fontWeight: FontWeight.w800,
                      color: AppColor.textHeading,
                    ),
                  ),
                  SizedBox(height: _scaleFor(context, 16)),
                  ProfilePostsGrid(
                    posts: state.posts,
                    isLoading: state.isLoadingPosts,
                    scaleFor: (val) => _scaleFor(context, val),
                    onPostTap: (post) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PostDetailScreen(post: post),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: _scaleFor(context, 40)),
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

  void _onEditProfile(BuildContext context, ProfileEntity profile) async {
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

  Future<void> _downloadProfileImage(
      BuildContext context, ProfileEntity profile) async {
    final bloc = context.read<ProfileBloc>();
    if (bloc.state is! ProfileSuccess || (bloc.state as ProfileSuccess).isDownloadingImage) return;

    bloc.add(const SetDownloadingImageEvent(true));

    try {
      // Delay to ensure the off-screen widget is rendered
      await Future.delayed(const Duration(milliseconds: 600));

      final boundary =
          _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) {
        throw Exception('Could not find share card boundary');
      }

      // Convert boundary to image with high pixel ratio for quality
      final image = await boundary.toImage(pixelRatio: 3.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        throw Exception('Could not generate image data');
      }

      final buffer = byteData.buffer.asUint8List();

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = await File('${tempDir.path}/$fileName').create();

      // Write bytes to file
      await file.writeAsBytes(buffer);

      // Share the file
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Connect with ${profile.fullName} on Peers Global Unity!');
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    } finally {
      bloc.add(const SetDownloadingImageEvent(false));
    }
  }
}
