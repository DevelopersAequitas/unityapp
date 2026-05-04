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
import 'package:unity/features/profile/presentation/widgets/profile_extensive_info.dart';
import 'package:unity/features/profile/presentation/widgets/profile_shimmer.dart';
import 'package:unity/features/profile/presentation/widgets/profile_referral_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_membership_row.dart';
import 'package:unity/features/profile/presentation/widgets/profile_connection_buttons.dart';
import 'package:unity/features/profile/presentation/widgets/profile_circles_section.dart';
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
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'dart:ui' as ui;
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:unity/widgets/profile_share_card.dart';
import 'package:file_saver/file_saver.dart';

class ProfileScreen extends StatefulWidget {
  final bool isOwnProfile;
  final String? userId;
  final ProfileEntity? userProfile;
  final VoidCallback? onConnectionStatusChanged;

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
  final GlobalKey _shareKey = GlobalKey();

  bool _isDownloading = false;

  double _scaleFor(double val) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 600) return val * 1.25;
    if (w >= 400) return val;
    return val * 0.85;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh profile data when app returns to foreground
      if (mounted) {
        context.read<ProfileBloc>().add(
              LoadProfileEvent(isOwnProfile: widget.userId == null),
            );
      }
    }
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
            onPressed: () {
              final state = context.read<ProfileBloc>().state;
              if (state is ProfileSuccess) {
                _onEditProfile(state.profile);
              }
            },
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
                                : () {
                                    Navigator.pop(bottomSheetContext);
                                    _showShareCardDialog(profile);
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
                            leading: Icon(
                              Iconsax.magic_star,
                              color: const Color(0xFF6C63FF),
                            ),
                            title: const Text('Welcome Creative'),
                            onTap: () {
                              Navigator.pop(bottomSheetContext);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      WelcomeCreativeTemplateScreen(
                                        memberName: profile.fullName,
                                        designation: profile.designation,
                                        companyName: profile.companyName,
                                        avatarUrl: profile.avatar,
                                        membershipTier: _mapMembershipTier(
                                          profile.membershipStatus,
                                        ),
                                      ),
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
            return Stack(
              children: [
                // Hidden share card for image generation
                Positioned(
                  left: -9999, // Off-screen
                  child: RepaintBoundary(
                    key: _shareKey,
                    child: Padding(
                      padding: const EdgeInsets.all(
                        40.0,
                      ), // Prevent shadow cutoff
                      child: ProfileShareCard(profile: state.profile),
                    ),
                  ),
                ),
                _buildProfileContent(context, state),
                if (state.isDownloadingImage || _isDownloading)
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
                            ProfileReferralSection(
                              referralCode:
                                  state.referralCode ?? profile.referralCode,
                              scaleFor: _scaleFor,
                            ),
                          ],
                          SizedBox(height: _scaleFor(24)),
                          ProfileMembershipRow(
                            profile: profile,
                            scaleFor: _scaleFor,
                          ),
                          if (profile.joinedCircles.isNotEmpty) ...[
                            SizedBox(height: _scaleFor(24)),
                            ProfileCirclesSection(
                              circles: profile.joinedCircles,
                              scaleFor: _scaleFor,
                            ),
                          ],
                          SizedBox(height: _scaleFor(24)),
                          ProfileExtensiveInfo(
                            profile: profile,
                            scaleFor: _scaleFor,
                          ),
                          if (!widget.isOwnProfile) ...[
                            SizedBox(height: _scaleFor(24)),
                            ProfileConnectionButtons(
                              profile: profile,
                              scaleFor: _scaleFor,
                            ),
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

  void _showShareCardDialog(ProfileEntity profile) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: ProfileShareCard(profile: profile),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _saveProfilePdfToDevice(profile);
                    },
                    icon: const Icon(Iconsax.document_download, size: 20),
                    label: const Text('Save PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColor.buttonbackgroundcolor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _shareProfilePdf(profile);
                    },
                    icon: const Icon(Iconsax.share, size: 20),
                    label: const Text('Share'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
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

  Future<Uint8List> _generatePdfBytes() async {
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

    // Create a PDF document and add the image to it
    final pdf = pw.Document();
    final pdfImage = pw.MemoryImage(buffer);

    // Make the PDF page exactly the size of the high-res image
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(imageWidth, imageHeight),
        margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain));
        },
      ),
    );

    return await pdf.save();
  }

  Future<void> _saveProfilePdfToDevice(ProfileEntity profile) async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final pdfBytes = await _generatePdfBytes();

      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';

      // Use file_saver to correctly interact with MediaStore/Downloads on Android 10+
      // saveAs() opens the system file picker so the user can save exactly where they want (e.g. Downloads)
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: pdfBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF downloaded successfully!'),
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving PDF: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  Future<void> _shareProfilePdf(ProfileEntity profile) async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final pdfBytes = await _generatePdfBytes();

      // Get temporary directory for sharing
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = await File('${tempDir.path}/$fileName').create();

      // Write bytes to file
      await file.writeAsBytes(pdfBytes);

      // Share the file
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Connect with ${profile.fullName} on Peers Global Unity!');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  /// Maps API `membership_status` to a user-friendly tier label.
  String _mapMembershipTier(String? status) {
    if (status == null) return 'Unity Peer';
    switch (status.toLowerCase()) {
      case 'chartered_peer':
      case 'chartered':
        return 'Chartered Peer';
      case 'free_peer':
      case 'member':
      case 'unity_peer':
      default:
        return 'Unity Peer';
    }
  }
}

class _ReadUserInfo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: const SafeArea(
        child: Text(
          'You can only read messages in this group.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
        ),
      ),
    );
  }
}
