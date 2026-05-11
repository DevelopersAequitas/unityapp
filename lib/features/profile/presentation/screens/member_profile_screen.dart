import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_header.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_basic_info.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_stats.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_experience.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_skills_interests.dart';
import 'package:unity/features/profile/presentation/widgets/member_profile_social_links.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/utils/scale_utils.dart';
import 'package:unity/widgets/schedule_meeting_dialog.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';

class MemberProfileScreen extends StatelessWidget {
  final String memberId;
  final String? displayName;
  final VoidCallback? onConnectionStatusChanged;

  const MemberProfileScreen({
    super.key,
    required this.memberId,
    this.displayName,
    this.onConnectionStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);

    return BlocProvider<ProfileBloc>(
      create: (context) => ProfileBloc.create()
        ..add(LoadProfileEvent(isOwnProfile: false, userId: memberId)),
      child: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          String title = displayName ?? 'Member Profile';
          List<Widget>? appBarActions;

          if (state is ProfileSuccess) {
            title = state.profile.fullName;
            appBarActions = [_buildMemberActionMenu(context, state.profile)];
          }

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: SharedAppBar(
              titleText: title,
              canShowBack: true,
              actions: appBarActions,
            ),
            body: _buildBody(context, state, scaleFor),
          );
        },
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
                LoadProfileEvent(isOwnProfile: false, userId: memberId),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state is ProfileSuccess) {
      final member = state.profile;

      return SingleChildScrollView(
        child: Column(
          children: [
            MemberProfileHeader(
              member: member,
              isConnecting: state.isConnecting,
              isActionLoading: state.isActionLoading,
              onAvatarTap: () {
                // Future: Open full screen image
              },
              onConnect: () async {
                await AccessControlService.refreshFromServerIfPossible();
                if (AccessControlService.isFreePeer) {
                  if (context.mounted) showSubscriptionBottomSheet(context);
                  return;
                }
                if (context.mounted) {
                  context.read<ProfileBloc>().add(ConnectUserEvent(memberId));
                  onConnectionStatusChanged?.call();
                }
              },
              onFollow: () {
                context.read<ProfileBloc>().add(ToggleFollowEvent(memberId));
              },
              onMessage: () async {
                _handleMessage(context, member);
              },
            ),

            // Note: Spacing is now handled inside MemberProfileHeader for better clickability/hit-testing
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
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
                  MemberProfileBasicInfo(
                    member: member,
                    connectionStatus: member.connectionStatus ?? 'none',
                  ),

                  MemberProfileStats(member: member),

                  MemberProfileExperience(member: member),

                  MemberProfileSkillsInterests(member: member),

                  MemberProfileSocialLinks(socialLinks: member.socialLinks),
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
            peerId: memberId,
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
              context.read<ProfileBloc>().add(BlockUserEvent(memberId)),
          isDestructive: true,
        );
        break;
      case 'remove':
        _showConfirmDialog(
          context,
          title: 'Remove Connection',
          content:
              'Are you sure you want to remove connection with ${member.fullName}?',
          onConfirm: () =>
              context.read<ProfileBloc>().add(RemoveConnectionEvent(memberId)),
          isDestructive: true,
        );
        break;
      case 'cancel':
        context.read<ProfileBloc>().add(CancelConnectionRequestEvent(memberId));
        break;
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
      final chat = await chatService.createOrGetChatWithUser(memberId);
      if (context.mounted) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
      }
    }
  }
}
