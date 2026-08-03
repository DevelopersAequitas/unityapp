import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';

import 'package:unity/features/leadership_chat/presentation/widgets/leadership_message_bubble.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class LeadershipMessageList extends StatefulWidget {
  const LeadershipMessageList({super.key});

  @override
  State<LeadershipMessageList> createState() => _LeadershipMessageListState();
}

class _LeadershipMessageListState extends State<LeadershipMessageList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<LeadershipChatBloc>().state;
      if (state is LeadershipChatLoaded) {
        context.read<LeadershipChatBloc>().add(
          LoadMoreLeadershipMessagesEvent(circleId: state.circleId),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadershipChatBloc, LeadershipChatState>(
      builder: (context, state) {
        if (state is LeadershipChatLoading) {
          return Center(
            child: CircularProgressIndicator(color: AppColor.primary),
          );
        } else if (state is LeadershipChatError) {
          return ErrorStateView(
            onRetry: () {},
          );
        } else if (state is LeadershipChatNotAuthorized) {
          return _buildNotAuthorized();
        } else if (state is LeadershipChatLoaded) {
          if (state.messages.isEmpty) return _buildEmptyState();

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            reverse: true,
            itemCount: state.hasReachedMax
                ? state.messages.length
                : state.messages.length + 1,
            itemBuilder: (context, index) {
              if (index >= state.messages.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Image.asset(
                    'assets/circlelogo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Not Authorized', style: AppTypography.bodyLarge.semiBold),
            const SizedBox(height: 8),
            Text(
              'Only leadership members of this circle can view and participate in this chat.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColor.textSecondary),
            ),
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
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 48,
            color: AppColor.primary.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'No messages yet',
            style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
          ),
        ],
      ),
    );
  }
}
