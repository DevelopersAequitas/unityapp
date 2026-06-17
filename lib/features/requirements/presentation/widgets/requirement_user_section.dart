import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/models/member_model.dart';
import '../../domain/entities/requirement.dart';

class RequirementUserSection extends StatelessWidget {
  final RequirementUser user;
  final bool isOwner;

  const RequirementUserSection({
    super.key,
    required this.user,
    required this.isOwner,
  });

  Future<void> _connectUser(
    BuildContext context,
    ConnectionService connectionService,
  ) async {
    try {
      await connectionService.sendConnectionRequest(user.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connection request sent')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColor.error,
          ),
        );
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    final connectionService = ConnectionService();
    final profileService = ProfileService();

    return FutureBuilder<Map<String, dynamic>>(
      future: profileService.getProfile(),
      builder: (context, profileSnapshot) {
        String? currentUserId;
        if (profileSnapshot.hasData &&
            profileSnapshot.data!['success'] == true) {
          final profileData = profileSnapshot.data!['data'];
          currentUserId = profileData['id']?.toString();
          if (currentUserId == null && profileData['data'] != null) {
            currentUserId = profileData['data']['id']?.toString();
          }
        }

        final isMe = currentUserId != null && currentUserId == user.id;

        return FutureBuilder<List<MemberListItem>>(
          future: connectionService.getMyConnections(),
          builder: (context, snapshot) {
            final isConnected =
                snapshot.hasData &&
                snapshot.data!.any((conn) => conn.id == user.id);

            return Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColor.primary.withValues(alpha: 0.1),
                  backgroundImage:
                      user.avatar != null && user.avatar!.startsWith('http')
                      ? NetworkImage(user.avatar!)
                      : null,
                  child: user.avatar == null || !user.avatar!.startsWith('http')
                      ? Text(
                          user.fullName[0].toUpperCase(),
                          style: AppTypography.titleSmall,
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: AppTypography.titleSmall.bold),
                      Text(
                        isMe ? 'Shared by You' : 'Requirement Shared By',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                if (!isOwner && !isMe)
                  isConnected
                      ? OutlinedButton.icon(
                          onPressed: null,
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Connected'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey,
                            side: const BorderSide(color: Colors.grey),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () =>
                              _connectUser(context, connectionService),
                          icon: const Icon(Icons.person_add, size: 16),
                          label: const Text('Connect'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
              ],
            );
          },
        );
      },
    );
  }
}
