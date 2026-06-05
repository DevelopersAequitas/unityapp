import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:file_saver/file_saver.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/post_detail/presentation/screens/post_detail_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/screens/followers_list_screen.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_basic_info.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_intro_video.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_stats.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_experience.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_skills_interests.dart';
import 'package:unity/features/profile/presentation/widgets/profile_social_links_section.dart';
import 'package:unity/features/profile/presentation/widgets/profile_posts_grid.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';

import 'package:unity/widgets/schedule_meeting_dialog.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/widgets/profile_modern_share_card.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';

class MemberProfileScreen extends StatefulWidget {
  final String memberId;
  final String? displayName;
  final bool? initialIsFollowing;
  final VoidCallback? onConnectionStatusChanged;

  const MemberProfileScreen({
    super.key,
    required this.memberId,
    this.displayName,
    this.initialIsFollowing,
    this.onConnectionStatusChanged,
  });

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  final GlobalKey _shareKey = GlobalKey();
  final int _selectedTemplateIndex = 0;
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => val;

    final peersState = context.read<PeersBloc>().state;
    final bool? isFollowing = widget.initialIsFollowing ?? 
        ((peersState is PeersLoaded) ? peersState.followedUserIds.contains(widget.memberId) : null);

    return BlocProvider<ProfileBloc>(
      create: (context) => ProfileBloc.create()
        ..add(
          LoadProfileEvent(
            isOwnProfile: false,
            userId: widget.memberId,
            initialIsFollowing: isFollowing,
          ),
        ),
      child: BlocListener<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileBlockSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
            widget.onConnectionStatusChanged?.call();
            Navigator.pop(context);
          }
        },
        child: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            String title = widget.displayName ?? 'Member Profile';
            List<Widget>? appBarActions;

            if (state is ProfileSuccess) {
              title = state.profile.fullName;
              appBarActions = [_buildMemberActionMenu(context, state.profile)];
            }

            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFDDE4FF), // More pronounced light indigo
                    Color(0xFFFFF1F1), // More pronounced light rose
                  ],
                ),
              ),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                extendBodyBehindAppBar: false,
                appBar: SharedAppBar(
                  titleText: title.toUpperCase(),
                  canShowBack: true,
                  actions: appBarActions,
                  isTransparent: true,
                  useRoundedCorners: false,
                ),
                bottomNavigationBar: _buildStickyActions(
                  context,
                  state,
                  scaleFor,
                ),
                body: Stack(
                  children: [
                    if (state is ProfileSuccess)
                      Positioned(
                        left: -9999,
                        child: RepaintBoundary(
                          key: _shareKey,
                          child: Padding(
                            padding: const EdgeInsets.all(40.0),
                            child: _selectedTemplateIndex == 0
                                ? ProfileShareCard(
                                    profile: state.profile,
                                    connectionsOverride: state.totalConnections,
                                    isSimplified: true,
                                  )
                                : ProfileModernShareCard(
                                    profile: state.profile,
                                    connectionsOverride: state.totalConnections,
                                  ),
                          ),
                        ),
                      ),
                    _buildBody(context, state, scaleFor),
                    if (_isDownloading)
                      Container(
                        color: Colors.black.withValues(alpha: 0.3),
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProfileState state,
    double Function(double) scaleFor,
  ) {
    if (state is ProfileLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ProfileError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: ${state.message}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.read<ProfileBloc>().add(
                LoadProfileEvent(isOwnProfile: false, userId: widget.memberId),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state is ProfileSuccess) {
      final member = state.profile;
      final mediaPosts = state.posts.where((post) {
        final hasImage = post.imageUrl != null && post.imageUrl!.isNotEmpty;
        final hasVideo = post.videoUrl != null && post.videoUrl!.isNotEmpty;
        return hasImage || hasVideo;
      }).toList();

      return SingleChildScrollView(
        child: Column(
          children: [
            MemberProfileHeader(
              member: member,
              isConnecting: state.isConnecting,
              isActionLoading: state.isActionLoading,
              onAvatarTap: () {
                if (member.avatar.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FullScreenImageViewer(
                        imageUrl: member.avatar,
                        heroTag: 'profile_${member.id}',
                      ),
                    ),
                  );
                }
              },
              onConnect: () async {
                await AccessControlService.refreshFromServerIfPossible();
                if (AccessControlService.isFreePeer) {
                  if (context.mounted) showSubscriptionBottomSheet(context);
                  return;
                }
                if (context.mounted) {
                  context.read<ProfileBloc>().add(
                    ConnectUserEvent(widget.memberId),
                  );
                  widget.onConnectionStatusChanged?.call();
                }
              },
              onFollow: () {
                context.read<ProfileBloc>().add(
                  ToggleFollowEvent(widget.memberId),
                );
                context.read<PeersBloc>().add(
                  SyncPeerStatusLocally(
                    memberId: widget.memberId,
                    isFollowing: true,
                  ),
                );
                widget.onConnectionStatusChanged?.call();
              },
              onMessage: () async {
                _handleMessage(context, member);
              },
            ),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(scaleFor(24)),
                  topRight: Radius.circular(scaleFor(24)),
                ),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(20),
                vertical: scaleFor(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MemberProfileIntroVideo(member: member, scaleFor: scaleFor),
                  MemberProfileBasicInfo(
                    member: member,
                    connectionStatus: member.connectionStatus ?? 'none',
                  ),
                  MemberProfileStats(
                    member: member,
                    postsCount: mediaPosts.length,
                    onFollowersTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FollowersListScreen(
                            userId: member.id,
                            userName: member.fullName,
                          ),
                        ),
                      );
                    },
                  ),
                  MemberProfileExperience(member: member),
                  MemberProfileSkillsInterests(member: member),
                  ProfileSocialLinksSection(
                    profile: member,
                    scaleFor: scaleFor,
                  ),
                  SizedBox(height: scaleFor(24)),
                  Text(
                    'Posts',
                    style: TextStyle(
                      fontSize: scaleFor(18),
                      fontWeight: FontWeight.w800,
                      color: AppColor.textHeading,
                    ),
                  ),
                  SizedBox(height: scaleFor(16)),
                  ProfilePostsGrid(
                    posts: mediaPosts,
                    isLoading: state.isLoadingPosts,
                    scaleFor: scaleFor,
                    onPostTap: (post) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PostDetailScreen(
                            post: post,
                            currentUserId: member.id,
                            currentUserDisplayName: member.fullName,
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: scaleFor(40)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildMemberActionMenu(BuildContext context, ProfileEntity member) {
    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';
    final isPending = status == 'pending' || status == 'requested';

    return PopupMenuButton<String>(
      color: AppColor.background,
      icon: const Icon(Icons.more_vert),
      onSelected: (value) => _handleMenuAction(context, value, member),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'schedule',
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: 20),
              SizedBox(width: 12),
              Text('Schedule Meeting'),
            ],
          ),
        ),
        if (isConnected)
          const PopupMenuItem(
            value: 'remove',
            child: Row(
              children: [
                Icon(Icons.person_remove_outlined, size: 20, color: Colors.red),
                SizedBox(width: 12),
                Text('Remove Connection', style: TextStyle(color: Colors.red)),
              ],
            ),
          ),
        if (isPending)
          const PopupMenuItem(
            value: 'cancel',
            child: Row(
              children: [
                Icon(Icons.cancel_outlined, size: 20),
                SizedBox(width: 12),
                Text('Cancel Request'),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'block',
          child: Row(
            children: [
              Icon(Icons.block, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Block User', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.share, size: 20),
              SizedBox(width: 12),
              Text('Share Profile'),
            ],
          ),
        ),
      ],
    );
  }

  void _handleMenuAction(
    BuildContext context,
    String action,
    ProfileEntity member,
  ) {
    switch (action) {
      case 'schedule':
        showDialog(
          context: context,
          builder: (innerContext) => ScheduleMeetingDialog(
            peerId: widget.memberId,
            peerName: member.fullName,
            onMeetingScheduled: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Meeting scheduled successfully!'),
                ),
              );
            },
          ),
        );
        break;
      case 'block':
        _showConfirmDialog(
          context,
          title: 'Block User',
          content: 'Are you sure you want to block ${member.fullName}?',
          onConfirm: () =>
              context.read<ProfileBloc>().add(BlockUserEvent(widget.memberId)),
          isDestructive: true,
        );
        break;
      case 'remove':
        _showConfirmDialog(
          context,
          title: 'Remove Connection',
          content:
              'Are you sure you want to remove connection with ${member.fullName}?',
          onConfirm: () => context.read<ProfileBloc>().add(
            RemoveConnectionEvent(widget.memberId),
          ),
          isDestructive: true,
        );
        break;
      case 'cancel':
        context.read<ProfileBloc>().add(
          CancelConnectionRequestEvent(widget.memberId),
        );
        break;
      case 'share':
        _showShareCardDialog(member);
        break;
    }
  }

  void _showShareCardDialog(ProfileEntity profile) {
    showDialog(
      context: context,
      builder: (dialogContext) {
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
                  child: ProfileShareCard(profile: profile, isSimplified: true),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);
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
                      Navigator.pop(dialogContext);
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

  Future<Uint8List> _generatePdfBytes() async {
    // Reduced delay to improve responsiveness
    await Future.delayed(const Duration(milliseconds: 200));
    final boundary =
        _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('Could not find share card boundary');

    // Slightly reduced pixel ratio for speed (3.0 is still very high quality)
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) throw Exception('Could not generate image data');

    final buffer = byteData.buffer.asUint8List();
    final pdf = pw.Document();
    final pdfImage = pw.MemoryImage(buffer);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          image.width.toDouble(),
          image.height.toDouble(),
        ),
        margin: pw.EdgeInsets.zero,
        build: (pw.Context context) =>
            pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain)),
      ),
    );

    return await pdf.save();
  }

  Future<void> _saveProfilePdfToDevice(ProfileEntity profile) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final pdfBytes = await _generatePdfBytes();
      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: pdfBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF downloaded successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _shareProfilePdf(ProfileEntity profile) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final pdfBytes = await _generatePdfBytes();
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'profile_${profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = await File('${tempDir.path}/$fileName').create();
      await file.writeAsBytes(pdfBytes);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Connect with ${profile.fullName} on Peers Global Unity!',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String content,
    required VoidCallback onConfirm,
    bool isDestructive = false,
  }) {
    showDialog(
      context: context,
      builder: (innerContext) => AlertDialog(
        backgroundColor: AppColor.background,
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(innerContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(innerContext);
              onConfirm();
            },
            style: isDestructive
                ? TextButton.styleFrom(foregroundColor: Colors.red)
                : null,
            child: Text(isDestructive ? title.split(' ')[0] : 'Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleMessage(
    BuildContext context,
    ProfileEntity member,
  ) async {
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(widget.memberId);
      if (context.mounted) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _buildStickyActions(
    BuildContext context,
    ProfileState state,
    double Function(double) scaleFor,
  ) {
    if (state is! ProfileSuccess) return const SizedBox.shrink();
    final member = state.profile;
    return Container(
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFDDE4FF), // Light indigo
            Color(0xFFFFF1F1), // Light rose
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: _buildPrimaryAction(context, state, member, scaleFor),
            ),
            SizedBox(width: scaleFor(12)),
            _buildFollowAction(context, state, member, scaleFor),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryAction(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    double Function(double) scaleFor,
  ) {
    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    if (status == 'connected') {
      return _actionButton(
        label: 'Message',
        onTap: () => _handleMessage(context, member),
        scaleFor: scaleFor,
        isPrimary: true,
      );
    } else if (status == 'pending' || status == 'requested') {
      return _actionButton(
        label: 'Requested',
        onTap: null,
        scaleFor: scaleFor,
        isPrimary: false,
        isLoading: state.isConnecting,
        backgroundColor: Colors.grey.shade100,
        textColor: Colors.grey.shade500,
        borderColor: Colors.grey.shade300,
      );
    } else {
      return _actionButton(
        label: 'Connect to Collaborate',
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) showSubscriptionBottomSheet(context);
            return;
          }
          if (context.mounted) {
            context.read<ProfileBloc>().add(ConnectUserEvent(widget.memberId));
            widget.onConnectionStatusChanged?.call();
          }
        },
        scaleFor: scaleFor,
        isPrimary: true,
        isLoading: state.isConnecting,
      );
    }
  }

  Widget _buildFollowAction(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    double Function(double) scaleFor,
  ) {
    return _actionButton(
      label: member.isFollowing ? 'Following' : 'Follow',
      onTap: () {
        if (member.isFollowing) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You are already following this user'),
            ),
          );
          return;
        }
        context.read<ProfileBloc>().add(ToggleFollowEvent(widget.memberId));
        context.read<PeersBloc>().add(
          SyncPeerStatusLocally(
            memberId: widget.memberId,
            isFollowing: true,
          ),
        );
        widget.onConnectionStatusChanged?.call();
      },
      scaleFor: scaleFor,
      isPrimary: !member.isFollowing,
      isLoading: state.isActionLoading,
      backgroundColor: Colors.white,
      textColor: AppColor.buttonbackgroundcolor,
      borderColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.5),
      width: member.isFollowing ? scaleFor(110) : scaleFor(90),
    );
  }

  Widget _actionButton({
    required String label,
    required VoidCallback? onTap,
    required double Function(double) scaleFor,
    bool isPrimary = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
    double? width,
  }) {
    return SizedBox(
      height: scaleFor(48),
      width: width,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              backgroundColor ??
              (isPrimary ? AppColor.buttonbackgroundcolor : Colors.white),
          foregroundColor:
              textColor ??
              (isPrimary ? Colors.white : AppColor.buttonbackgroundcolor),
          elevation: isPrimary ? 2 : 0,
          padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(scaleFor(12)),
            side: borderColor != null
                ? BorderSide(color: borderColor)
                : BorderSide.none,
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: scaleFor(20),
                width: scaleFor(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    textColor ??
                        (isPrimary
                            ? Colors.white
                            : AppColor.buttonbackgroundcolor),
                  ),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(14),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
      ),
    );
  }
}
