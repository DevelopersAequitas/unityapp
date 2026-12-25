import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_chat_bloc.dart';
import '../../bloc/discussion_chat_event.dart';
import '../../bloc/discussion_chat_state.dart';
import '../discussion_loader.dart';
import 'chat_message_card.dart';

class ChatList extends StatefulWidget {
  const ChatList(this.state, {super.key});
  final DiscussionChatState state;
  @override
  State<ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<ChatList> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showLatest() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final messages = state.messages;
    final bloc = context.read<DiscussionChatBloc>();
    return BlocListener<DiscussionChatBloc, DiscussionChatState>(
      listener: (_, state) {
        if (state.outcome is ChatListUpdated) _showLatest();
      },
      child: RefreshIndicator(
        onRefresh: () {
          final count = bloc.state.loadCount;
          final done = bloc.stream.firstWhere(
            (next) => next.loadCount != count || !next.access.isAvailable,
            orElse: () => bloc.state,
          );
          bloc.add(const ChatPageRequested());
          return done;
        },
        child: ListView(
          reverse: true,
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          children: [
            if (state.error.isNotEmpty) ...[
              Text(state.error),
              TextButton(
                onPressed: () => bloc.add(const ChatPageRequested()),
                child: const Text('Retry'),
              ),
            ] else if (messages.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: state.isLoading
                    ? const DiscussionProgress('Loading messages…')
                    : const Center(
                        child: Text('Say hi and share what you do.'),
                      ),
              ),
            for (final message in messages)
              ChatMessageCard(message, key: ValueKey(message.id)),
            if (state.hasMore)
              TextButton(
                onPressed: state.isLoading
                    ? null
                    : () => bloc.add(ChatPageRequested(state.pages.length + 1)),
                child: const Text('More messages'),
              ),
          ],
        ),
      ),
    );
  }
}
