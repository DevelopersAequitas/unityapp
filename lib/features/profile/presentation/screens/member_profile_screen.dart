import 'dart:io';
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
import 'package:flutter/services.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/profile_connection_buttons.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_about_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_contact_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_intro_video.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_experience.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_expertise_section.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_business_section.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart' hide BlockUserEvent;
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';

import 'package:unity/widgets/schedule_meeting_dialog.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/widgets/profile_modern_share_card.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';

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

  final Map<String, bool> _likedStates = {};
  final Map<String, int> _likeCounts = {};
  final Map<String, int> _commentCounts = {};

  List<Map<String, dynamic>> _mutualConnections = [];

  @override
  void initState() {
    super.initState();
    _loadMutualConnections();
  }

  void _loadMutualConnections() async {
    if (!mounted) return;
    try {
      final response = await ConnectionService().getMutualConnections(widget.memberId);
      if (response['success'] == true && mounted) {
        final data = response['data'] as Map<String, dynamic>?;
        if (data != null) {
          final conns = data['connections'] as List<dynamic>? ?? [];
          setState(() {
            _mutualConnections = conns.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => val;

    final peersState = context.read<PeersBloc>().state;
    final bool? isFollowing =
        widget.initialIsFollowing ??
        ((peersState is PeersLoaded)
            ? peersState.followedUserIds.contains(widget.memberId)
            : null);

    // Retrieve the logged-in user's own profile from the root ProfileBloc
    ProfileEntity? ownProfile;
    try {
      final rootProfileState = context.read<ProfileBloc>().state;
      if (rootProfileState is ProfileSuccess) {
        ownProfile = rootProfileState.profile;
      }
    } catch (_) {}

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
          if (state is ProfileSuccess) {
            final visibility =
                state.profile.contactVisibility?.toLowerCase() ?? 'everyone';
            final status =
                state.profile.connectionStatus?.toLowerCase() ?? 'none';
            debugPrint(
              '\x1B[35m==================================================\x1B[0m',
            );
            debugPrint(
              '\x1B[33m[Peer-Profile] Opening Peer Profile: ${state.profile.fullName}\x1B[0m',
            );
            debugPrint(
              '\x1B[36m[Peer-Profile] Contact Visibility Status: $visibility\x1B[0m',
            );
            debugPrint(
              '\x1B[32m[Peer-Profile] Peer Connection Status: $status\x1B[0m',
            );
            debugPrint(
              '\x1B[35m==================================================\x1B[0m',
            );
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
                gradient: AppColor.screenGradient,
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
                    _buildBody(context, state, scaleFor, ownProfile),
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
    ProfileEntity? ownProfile,
  ) {
    if (state is ProfileLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ProfileError) {
      return ErrorStateView(
        errorMessage: state.message,
        screenName: 'Member Profile',
        onRetry: () => context.read<ProfileBloc>().add(
          LoadProfileEvent(isOwnProfile: false, userId: widget.memberId),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MemberProfileHeader(
              member: member,
              postsCount: member.creativesCount > 0 ? member.creativesCount : mediaPosts.length,
              isConnecting: state.isConnecting,
              isActionLoading: state.isActionLoading,
              networkConnections: [
                for (final c in _mutualConnections)
                  (
                    name: c['name']?.toString() ?? '',
                    avatarUrl: c['profile_photo']?.toString() ?? '',
                  ),
              ],
              isMutual: true,
              onNetworkRowTap: _mutualConnections.isEmpty
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => BlocProvider.value(
                            value: context.read<PeersBloc>(),
                            child: PeersListScreen(
                              title: 'Mutual Connections',
                              items: _mutualConnections,
                            ),
                          ),
                        ),
                      );
                    },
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
              onConnect: () => _handleConnectAction(context),
              onFollow: () => _handleFollowAction(context, member),
              onMessage: () => _handleMessage(context, member),
            ),
            if (!member.isOwnProfile) ...[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: scaleFor(16),
                  vertical: scaleFor(8),
                ),
                child: ProfileConnectionButtons(
                  profile: member,
                  scaleFor: scaleFor,
                ),
              ),
            ],

            // Intro Video (if exists)
            MemberProfileIntroVideo(member: member, scaleFor: scaleFor),

            // About/Bio Card
            MemberProfileAboutSection(member: member),

            // Contact Card (masked/unmasked connections)
            MemberProfileContactSection(
              member: member,
              ownProfile: ownProfile,
            ),

            // Professional Experience Row Card
            MemberProfileExperience(member: member),

            // Expertise, Skills & Collaboration Card
            MemberProfileExpertiseSection(member: member),

            // Business Profile Card Grid
            MemberProfileBusinessSection(member: member),

            // Posts Section
            if (mediaPosts.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: scaleFor(16),
                  vertical: scaleFor(6),
                ),
                child: Text(
                  'POSTS',
                  style: TextStyle(
                    fontSize: scaleFor(10.5),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: mediaPosts.length,
                itemBuilder: (context, index) {
                  final post = mediaPosts[index];
                  final isLiked = _likedStates[post.id] ?? post.isLiked;
                  final likesCount = _likeCounts[post.id] ?? post.likes;
                  final commentsCount =
                      _commentCounts[post.id] ?? post.comments;

                  final displayPost = post.copyWith(
                    isLiked: isLiked,
                    likes: likesCount,
                    comments: commentsCount,
                  );

                  return PostCard(
                    post: displayPost,
                    onLike: () {
                      final currentLiked =
                          _likedStates[post.id] ?? post.isLiked;
                      final newLiked = !currentLiked;
                      final currentLikes = _likeCounts[post.id] ?? post.likes;
                      final newLikes = newLiked
                          ? currentLikes + 1
                          : (currentLikes > 0 ? currentLikes - 1 : 0);

                      setState(() {
                        _likedStates[post.id] = newLiked;
                        _likeCounts[post.id] = newLikes;
                      });

                      context.read<PostFeedBloc>().add(
                        ToggleLikeEvent(postId: post.id, isLiked: currentLiked),
                      );
                    },
                    onComment: () async {
                      final updatedPost = await showModalBottomSheet<PostModel>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => CommentBottomSheet(post: post),
                      );
                      if (updatedPost != null) {
                        setState(() {
                          _commentCounts[post.id] = updatedPost.comments;
                          _likeCounts[post.id] = updatedPost.likes;
                          _likedStates[post.id] = updatedPost.isLiked;
                        });
                      }
                    },
                    onShare: () async {
                      try {
                        final shareText = displayPost.content.isNotEmpty
                            ? displayPost.content
                            : 'Check out this post from ${displayPost.userName}';
                        await SharePlus.instance.share(
                          ShareParams(text: shareText),
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                        }
                      }
                    },
                    onReport: () {},
                    onBlock: () {},
                    currentUserId: member.id,
                    currentUserDisplayName: member.fullName,
                  );
                },
              ),
            ],
            SizedBox(height: scaleFor(40)),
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
        // Connected State Actions
        if (isConnected) ...[
          const PopupMenuItem(
            value: 'schedule',
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined, size: 20),
                SizedBox(width: 12),
                Text('Schedule Meeting'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'collaborate_propose',
            child: Row(
              children: [
                Icon(Icons.handshake_outlined, size: 20),
                SizedBox(width: 12),
                Text('Propose Collaboration'),
              ],
            ),
          ),
        ],

        // Pending State Actions
        if (isPending) ...[
          const PopupMenuItem(
            value: 'schedule',
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined, size: 20),
                SizedBox(width: 12),
                Text('Schedule Meeting'),
              ],
            ),
          ),
        ],

        // Not Connected State Actions
        if (!isConnected && !isPending) ...[
          const PopupMenuItem(
            value: 'connect',
            child: Row(
              children: [
                Icon(Icons.handshake_outlined, size: 20),
                SizedBox(width: 12),
                Text('Connect to Collaborate'),
              ],
            ),
          ),
        ],

        const PopupMenuItem(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.ios_share_outlined, size: 20),
              SizedBox(width: 12),
              Text('Share Profile'),
            ],
          ),
        ),

        const PopupMenuDivider(),

        if (isPending)
          const PopupMenuItem(
            value: 'cancel',
            child: Row(
              children: [
                Icon(Icons.cancel_outlined, size: 20, color: Colors.red),
                SizedBox(width: 12),
                Text('Withdraw Request', style: TextStyle(color: Colors.red)),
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

        const PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              Icon(Icons.flag_outlined, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Report Profile', style: TextStyle(color: Colors.red)),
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
      case 'collaborate_propose':
      case 'connect':
        _handleConnectAction(context);
        break;
      case 'report':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted successfully!')),
        );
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
    await Future.delayed(const Duration(milliseconds: 200));
    final boundary =
        _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('Could not find share card boundary');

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
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(widget.memberId);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(widget.memberId);
      }
      // Patch otherUser with known avatar/name if API returned null
      final peerName = member.fullName;
      final peerAvatarUrl = member.avatar.isNotEmpty ? member.avatar : null;
      if (chat.otherUser != null &&
          (chat.otherUser!.profilePhotoUrl == null ||
              chat.otherUser!.profilePhotoUrl!.isEmpty) &&
          (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty)) {
        chat = chat.copyWith(
          otherUser: chat.otherUser!.copyWith(
            profilePhotoUrl: peerAvatarUrl,
            displayName: peerName,
          ),
        );
      } else if (chat.otherUser == null) {
        chat = chat.copyWith(
          otherUser: ChatUser(
            id: widget.memberId,
            displayName: peerName,
            profilePhotoUrl: peerAvatarUrl,
          ),
        );
      }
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

  Future<void> _handleConnectAction(BuildContext context) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) showSubscriptionBottomSheet(context);
      return;
    }
    if (context.mounted) {
      context.read<ProfileBloc>().add(ConnectUserEvent(widget.memberId));
      widget.onConnectionStatusChanged?.call();
    }
  }

  Future<void> _handleFollowAction(
    BuildContext context,
    ProfileEntity member,
  ) async {
    if (member.isFollowing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are already following this user')),
      );
      return;
    }
    context.read<ProfileBloc>().add(ToggleFollowEvent(widget.memberId));
    context.read<PeersBloc>().add(
      SyncPeerStatusLocally(memberId: widget.memberId, isFollowing: true),
    );
    widget.onConnectionStatusChanged?.call();
  }

  Widget _buildStickyActions(
    BuildContext context,
    ProfileState state,
    double Function(double) scaleFor,
  ) {
    if (state is! ProfileSuccess) return const SizedBox.shrink();
    final member = state.profile;
    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(10),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: AppColor.borderLight)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Primary Action Button (Connect, Message, or Request Sent)
                Expanded(
                  child: _buildPrimaryStickyButton(
                    context,
                    state,
                    member,
                    status,
                    scaleFor,
                  ),
                ),
                SizedBox(width: scaleFor(9)),
                // Secondary action: Schedule Meeting if connected, "Say Hi" if not connected
                if (isConnected) ...[
                  _buildSecondaryIconButton(context, member, status, scaleFor),
                  SizedBox(width: scaleFor(9)),
                ] else ...[
                  Expanded(
                    child: _actionButton(
                      label: 'Say Hi',
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => _handleMessage(context, member),
                      scaleFor: scaleFor,
                      isPrimary: false,
                      borderColor: AppColor.borderLight,
                    ),
                  ),
                  SizedBox(width: scaleFor(9)),
                ],
                // Follow/Following icon button
                _buildFollowIconButton(context, state, member, scaleFor),
              ],
            ),
            SizedBox(height: scaleFor(7)),
            // Hint Text Below Row
            _buildHintText(status, member, scaleFor),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryStickyButton(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    String status,
    double Function(double) scaleFor,
  ) {
    final isConnected = status == 'connected';
    final isPending = status == 'pending' || status == 'requested';

    if (isConnected) {
      return _actionButton(
        label: 'Message',
        icon: Icons.chat_bubble,
        onTap: () => _handleMessage(context, member),
        scaleFor: scaleFor,
        isPrimary: true,
      );
    } else if (isPending) {
      return _actionButton(
        label: 'Request Sent',
        icon: Icons.schedule,
        onTap: null,
        scaleFor: scaleFor,
        isPrimary: false,
        backgroundColor: Colors.amber.shade600,
        textColor: Colors.white,
        borderColor: Colors.amber.shade700,
      );
    } else {
      return _actionButton(
        label: 'Connect',
        icon: Icons.handshake,
        onTap: () => _handleConnectAction(context),
        scaleFor: scaleFor,
        isPrimary: true,
        isLoading: state.isConnecting,
      );
    }
  }

  Widget _buildSecondaryIconButton(
    BuildContext context,
    ProfileEntity member,
    String status,
    double Function(double) scaleFor,
  ) {
    return Container(
      width: scaleFor(46),
      height: scaleFor(46),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColor.borderLight, width: 1.5),
      ),
      child: IconButton(
        icon: Icon(
          Icons.calendar_month_outlined,
          color: AppColor.primary,
          size: scaleFor(22),
        ),
        tooltip: 'Schedule Meeting',
        onPressed: () {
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
        },
      ),
    );
  }

  Widget _buildFollowIconButton(
    BuildContext context,
    ProfileSuccess state,
    ProfileEntity member,
    double Function(double) scaleFor,
  ) {
    final isFollowing = member.isFollowing;
    final icon = isFollowing ? Icons.check_circle : Icons.person_add_outlined;
    final iconColor = isFollowing ? Colors.white : AppColor.primary;
    final bgColor = isFollowing ? AppColor.primary : Colors.white;
    final borderColor = isFollowing ? AppColor.primary : AppColor.borderLight;

    return Container(
      width: scaleFor(46),
      height: scaleFor(46),
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: IconButton(
        icon: Icon(icon, color: iconColor, size: scaleFor(22)),
        tooltip: isFollowing ? 'Following' : 'Follow',
        onPressed: () => _handleFollowAction(context, member),
      ),
    );
  }

  Widget _buildHintText(
    String status,
    ProfileEntity member,
    double Function(double) scaleFor,
  ) {
    final isConnected = status == 'connected';
    final isPending = status == 'pending' || status == 'requested';

    if (isConnected) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: AppColor.success, size: scaleFor(13)),
          SizedBox(width: scaleFor(4)),
          Text(
            'Connected · full collaboration unlocked',
            style: TextStyle(
              fontSize: scaleFor(10.5),
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      );
    } else if (isPending) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.schedule, color: AppColor.warning, size: scaleFor(13)),
          SizedBox(width: scaleFor(4)),
          Flexible(
            child: Text(
              'Waiting for ${member.firstName ?? member.fullName} to accept · you can still message & follow',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            color: Colors.grey.shade400,
            size: scaleFor(13),
          ),
          SizedBox(width: scaleFor(4)),
          Text(
            'Connect to unlock contact details & collaboration',
            style: TextStyle(
              fontSize: scaleFor(10.5),
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      );
    }
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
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
      height: scaleFor(46),
      width: width,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: isLoading
            ? const SizedBox.shrink()
            : Icon(icon, size: scaleFor(20)),
        label: isLoading
            ? SizedBox(
                height: scaleFor(20),
                width: scaleFor(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    textColor ?? (isPrimary ? Colors.white : AppColor.primary),
                  ),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(14.5),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              backgroundColor ?? (isPrimary ? AppColor.primary : Colors.white),
          foregroundColor:
              textColor ?? (isPrimary ? Colors.white : AppColor.primary),
          elevation: isPrimary ? 2 : 0,
          padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(scaleFor(100)),
            side: borderColor != null
                ? BorderSide(color: borderColor)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
