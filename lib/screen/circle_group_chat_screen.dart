import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_bloc.dart';
import 'package:unity/bloc/circle_chat/circle_chat_event.dart';
import 'package:unity/bloc/circle_chat/circle_chat_state.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/widgets/circle_chat_widget/circle_chat_inputbar.dart';

class CircleGroupChatScreen extends StatelessWidget {
  final CircleModel circle;
  const CircleGroupChatScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CircleChatBloc(chatService: CircleChatService())
        ..add(LoadCircleMessagesEvent(circleId: circle.id)),
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F2F5),
        appBar: SharedAppBar(
          title: _AppBarTitle(circle: circle),
          canShowBack: true,
        ),
        body: Column(
          children: [
            Expanded(child: _MessageList(circleId: circle.id)),
            _CircleChatInput(circleId: circle.id),
          ],
        ),
      ),
    );
  }
}

class _AppBarTitle extends StatelessWidget {
  final CircleModel circle;
  const _AppBarTitle({required this.circle});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(circle.name, style: AppTypography.bodyMedium.semiBold),
        Text(circle.tagline, style: AppTypography.captionSmall.withColor(AppColor.textSecondary)),
      ],
    );
  }
}

class _MessageList extends StatefulWidget {
  final String circleId;
  const _MessageList({required this.circleId});

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  final ScrollController _scrollController = ScrollController();

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CircleChatBloc, CircleChatState>(
      listener: (context, state) {
        if (state is CircleChatLoaded) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
        }
      },
      builder: (context, state) {
        if (state is CircleChatLoading) return const Center(child: CircularProgressIndicator());
        if (state is CircleChatError) return _ErrorState(circleId: widget.circleId, message: state.message);
        if (state is CircleChatLoaded) {
          if (state.messages.isEmpty) return const _EmptyState();
          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: state.messages.length,
            itemBuilder: (ctx, i) => _MessageBubble(message: state.messages[i]),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final CircleChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMe = message.isMine;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFE7FFDB) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1))],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) Text(message.sender.name, style: AppTypography.captionSmall.semiBold.withColor(AppColor.primary)),
            Text(message.messageText, style: AppTypography.bodyMedium),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message.formattedTime(), style: AppTypography.captionSmall.withColor(AppColor.textSecondary).copyWith(fontSize: 10)),
                if (isMe) Icon(message.readCount > 0 ? Icons.done_all : Icons.done, size: 14, color: message.readCount > 0 ? Colors.blue : Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleChatInput extends StatefulWidget {
  final String circleId;
  const _CircleChatInput({required this.circleId});

  @override
  State<_CircleChatInput> createState() => _CircleChatInputState();
}

class _CircleChatInputState extends State<_CircleChatInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return CircleChatInputBar(
      messageController: _controller,
      focusNode: _focusNode,
      selectedFiles: const [],
      isRecordingVoice: false,
      isEmojiPickerVisible: false,
      onToggleEmoji: () {},
      onShowAttachments: () {},
      onTakePhoto: () {},
      onSend: () {
        final text = _controller.text.trim();
        if (text.isNotEmpty) {
          context.read<CircleChatBloc>().add(SendCircleMessageEvent(circleId: widget.circleId, text: text));
          _controller.clear();
        }
      },
      onToggleVoice: () {},
      onRemoveFile: (i) {},
      recordingDuration: 0,
      recordingSwipeOffset: Offset.zero,
      onRecordingDragUpdate: (d) {},
      onRecordingDragEnd: (d) {},
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

class _ErrorState extends StatelessWidget {
  final String circleId;
  final String message;
  const _ErrorState({required this.circleId, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message),
          TextButton(onPressed: () => context.read<CircleChatBloc>().add(LoadCircleMessagesEvent(circleId: circleId)), child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(child: Text('No messages yet', style: AppTypography.bodyMedium.withColor(AppColor.textSecondary)));
  }
}
