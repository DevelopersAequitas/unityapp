import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_chat_bloc.dart';
import '../../bloc/discussion_chat_event.dart';
import '../../bloc/discussion_chat_state.dart';
import '../../discussion_colors.dart';

class ChatComposer extends StatefulWidget {
  const ChatComposer(this.state, {super.key});
  final DiscussionChatState state;
  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  InputDecoration _decoration(BuildContext context) {
    final colors = DiscussionColors.of(context);
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: side,
    );
    return InputDecoration(
      hintText: 'Write a message',
      filled: true,
      fillColor: colors.panel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: border(BorderSide.none),
      enabledBorder: border(BorderSide(color: colors.border)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DiscussionChatState(:access, :isSending, :isPinning) = widget.state;
    final bloc = context.read<DiscussionChatBloc>();
    final space =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return BlocListener<DiscussionChatBloc, DiscussionChatState>(
      listener: (_, state) {
        if (state.outcome is ChatMessageAccepted) _input.clear();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            if (access.canPin)
              IconButton(
                tooltip: 'Pin message',
                isSelected: isPinning,
                onPressed: isSending
                    ? null
                    : () => bloc.add(const ChatPinToggled()),
                icon: Icon(
                  Icons.push_pin_outlined,
                  color: isPinning
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
            Expanded(
              child: TextField(
                controller: _input,
                enabled: !isSending,
                minLines: 1,
                maxLines: space < 260 ? 1 : 3,
                decoration: _decoration(context),
              ),
            ),
            IconButton(
              tooltip: 'Send',
              onPressed: isSending
                  ? null
                  : () => bloc.add(ChatMessageSubmitted(_input.text)),
              icon: const Icon(Icons.send_outlined),
            ),
          ],
        ),
      ),
    );
  }
}
