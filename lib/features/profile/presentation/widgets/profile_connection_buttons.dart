import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/profile_entity.dart';
import 'package:unity/models/chat_models.dart';

import 'package:unity/services/app_config_service.dart';

class ProfileConnectionButtons extends StatefulWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileConnectionButtons({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  State<ProfileConnectionButtons> createState() => _ProfileConnectionButtonsState();
}

class _ProfileConnectionButtonsState extends State<ProfileConnectionButtons> {
  bool _isConnecting = false;
  bool _isMessaging = false;

  Future<void> _handleConnect(BuildContext context) async {
    if (_isConnecting) return;
    setState(() => _isConnecting = true);
    try {
      await AccessControlService.refreshFromServerIfPossible();
      final bool isFree = AccessControlService.isFreePeer;
      if (context.mounted) {
        context.read<ProfileBloc>().add(ConnectUserEvent(widget.profile.id));
      }
      if (isFree && AppConfigService.instance.isFeatureEnabled('subscriptions')) {
        if (context.mounted) {
          Navigator.of(context).push(SubscriptionScreen.route());
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _handleMessage(BuildContext context) async {
    if (_isMessaging) return;
    setState(() => _isMessaging = true);
    try {
      await AccessControlService.refreshFromServerIfPossible();
      if (AccessControlService.isFreePeer &&
          AppConfigService.instance.isFeatureEnabled('subscriptions')) {
        if (context.mounted) {
          await showSubscriptionBottomSheet(context);
        }
        return;
      }
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(widget.profile.id);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(widget.profile.id);
      }
      // Patch otherUser with known avatar/name if API returned null
      final peerName = widget.profile.fullName;
      final peerAvatarUrl = widget.profile.avatar.isNotEmpty ? widget.profile.avatar : null;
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
            id: widget.profile.id,
            displayName: peerName,
            profilePhotoUrl: peerAvatarUrl,
          ),
        );
      }
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error initiating chat: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isMessaging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showChat = AppConfigService.instance.isFeatureEnabled('chat_messaging');

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _handleConnect(context),
            icon: _isConnecting
                ? SizedBox(
                    width: widget.scaleFor(16),
                    height: widget.scaleFor(16),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.person_add_outlined, size: 20),
            label: Text(widget.profile.isFollowing ? 'Disconnect' : 'Connect'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: widget.scaleFor(12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(widget.scaleFor(12)),
              ),
            ),
          ),
        ),
        if (showChat) ...[
          SizedBox(width: widget.scaleFor(12)),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _handleMessage(context),
              icon: _isMessaging
                  ? SizedBox(
                      width: widget.scaleFor(16),
                      height: widget.scaleFor(16),
                      child: CircularProgressIndicator(
                        color: AppColor.primary,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.mail_outline, size: 20),
              label: const Text('Message'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.primary,
                side: BorderSide(color: AppColor.primary),
                padding: EdgeInsets.symmetric(vertical: widget.scaleFor(12)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(widget.scaleFor(12)),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
