import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/features/leadership_chat/presentation/widgets/leadership_message_bubble.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class LeadershipMessageList extends StatelessWidget {
  const LeadershipMessageList({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
      builder: (context, state) {
        if (state is LeadershipChatLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColor.primary));
        } else if (state is LeadershipChatError) {
          return Center(child: Text(state.message));
        } else if (state is LeadershipChatNotAuthorized) {
          return _buildNotAuthorized();
        } else if (state is LeadershipChatLoaded) {
          if (state.messages.isEmpty) return _buildEmptyState();

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            reverse: true,
            itemCount: state.messages.length,
            itemBuilder: (context, index) {
              final message = state.messages[index];
              return LeadershipMessageBubble(
                message: message, 
                isSelectionMode: state.isSelectionMode,
                isSelected: state.selectedMessageIds.contains(message.id),
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildNotAuthorized() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: AppColor.primary.withOpacity(0.1), shape: BoxShape.circle),
              child: ClipOval(child: Padding(padding: const EdgeInsets.all(16.0), child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain))),
            ),
            const SizedBox(height: 16),
            Text('Not Authorized', style: AppTypography.bodyLarge.semiBold),
            const SizedBox(height: 8),
            const Text('Only leadership members of this circle can view and participate in this chat.', textAlign: TextAlign.center, style: TextStyle(color: AppColor.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppColor.primary.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text('No messages yet', style: AppTypography.bodyMedium.withColor(AppColor.textSecondary)),
        ],
      ),
    );
  }
}
