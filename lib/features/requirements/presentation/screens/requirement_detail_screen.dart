import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/member_model.dart';
import '../../domain/entities/requirement.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import 'package:unity/services/profile_service.dart';

class RequirementDetailScreen extends StatelessWidget {
  final Requirement requirement;
  final bool isOwner;

  const RequirementDetailScreen({
    super.key,
    required this.requirement,
    this.isOwner = false,
  });

  Future<void> _connectUser(BuildContext context, ConnectionService connectionService) async {
    if (requirement.user == null) return;
    try {
      await connectionService.sendConnectionRequest(requirement.user!.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connection request sent')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColor.error),
        );
      }
    }
  }

  Future<void> _messageUser(BuildContext context, ChatService chatService) async {
    if (requirement.user == null) return;
    try {
      final chat = await chatService.createOrGetChatWithUser(requirement.user!.id);
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColor.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RequirementBloc, RequirementState>(
      listener: (context, state) {
        if (state is RequirementSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
          if (state.message.contains('completed')) {
            Navigator.pop(context);
          }
        } else if (state is RequirementError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColor.error),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(title: const Text('Requirement Details')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Details Section
              if (requirement.user != null) ...[
                _buildUserSection(context),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 24),
              ],

              // Header with Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      requirement.subject,
                      style: AppTypography.title.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: requirement.isOpen
                          ? AppColor.successLight
                          : AppColor.textTertiary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      requirement.status.toUpperCase(),
                      style: AppTypography.labelSmall.semiBold.withColor(
                        requirement.isOpen ? AppColor.success : AppColor.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Submitted on ${DateFormat('MMM dd, yyyy').format(DateTime.parse(requirement.submittedAt))}',
                style: AppTypography.caption,
              ),
              const SizedBox(height: 24),
              
              // Chips for Category and Location
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (requirement.category != null)
                    _buildInfoChip(Icons.category, requirement.category!, AppColor.primary),
                  if (requirement.cityName != null)
                    _buildInfoChip(
                      Icons.location_on,
                      '${requirement.cityName}${requirement.regionLabel != null ? ', ${requirement.regionLabel}' : ''}',
                      AppColor.info,
                    ),
                ],
              ),
              
              const SizedBox(height: 24),
              Text('Description', style: AppTypography.titleSmall.bold),
              const SizedBox(height: 8),
              Text(requirement.description, style: AppTypography.body),
              
              if (requirement.media.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('Attachments', style: AppTypography.titleSmall.bold),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: requirement.media.length,
                    itemBuilder: (context, index) {
                      final media = requirement.media[index];
                      final imageUrl = media.url ?? 'https://peersunity.com/api/v1/files/${media.id}';
                      return Container(
                        margin: const EdgeInsets.only(right: 12),
                        width: 150,
                        decoration: BoxDecoration(
                          color: AppColor.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColor.divider.withOpacity(0.3)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Icon(Icons.broken_image, color: AppColor.textTertiary),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              
              const SizedBox(height: 48),

              // Owner Action Button: Mark as Completed
              if (isOwner && requirement.isOpen)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      context.read<RequirementBloc>().add(
                            CompleteRequirementEvent(requirement.id),
                          );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.success,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Mark as Completed', style: AppTypography.button),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserSection(BuildContext context) {
    if (requirement.user == null) return const SizedBox.shrink();
    
    final user = requirement.user!;
    final connectionService = ConnectionService();
    final chatService = ChatService();
    final profileService = ProfileService();

    return FutureBuilder<Map<String, dynamic>>(
      future: profileService.getProfile(),
      builder: (context, profileSnapshot) {
        String? currentUserId;
        if (profileSnapshot.hasData && profileSnapshot.data!['success'] == true) {
          final profileData = profileSnapshot.data!['data'];
          currentUserId = profileData['id']?.toString();
          // Also try common nested paths if id is not at root
          if (currentUserId == null && profileData['data'] != null) {
            currentUserId = profileData['data']['id']?.toString();
          }
        }
        
        final isMe = currentUserId != null && currentUserId == user.id;

        return FutureBuilder<List<MemberListItem>>(
          future: connectionService.getMyConnections(),
          builder: (context, snapshot) {
            final isConnected = snapshot.hasData && 
                                snapshot.data!.any((conn) => conn.id == user.id);
            
            return Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColor.primary.withOpacity(0.1),
                  backgroundImage: user.avatar != null && user.avatar!.startsWith('http') 
                      ? NetworkImage(user.avatar!) 
                      : null,
                  child: user.avatar == null || !user.avatar!.startsWith('http')
                      ? Text(user.fullName[0].toUpperCase(), style: AppTypography.titleSmall)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: AppTypography.titleSmall.bold),
                      Text(isMe ? 'Shared by You' : 'Requirement Shared By', style: AppTypography.caption),
                    ],
                  ),
                ),
                if (!isOwner && !isMe)
                  isConnected
                      ? OutlinedButton.icon(
                          onPressed: () => _messageUser(context, chatService),
                          icon: const Icon(Icons.message, size: 16),
                          label: const Text('Message'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.primary,
                            side: const BorderSide(color: AppColor.primary),
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => _connectUser(context, connectionService),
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

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label, style: AppTypography.labelMedium.medium.withColor(color)),
        ],
      ),
    );
  }
}
