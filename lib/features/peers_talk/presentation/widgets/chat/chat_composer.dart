import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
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
  String? _problem;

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

  void _send() {
    if (widget.state.isSending || _input.text.trim().isEmpty) return;
    setState(() => _problem = null);
    context.read<DiscussionChatBloc>().add(ChatMessageSubmitted(_input.text));
  }

  void _onOutcome(BuildContext context, DiscussionChatState state) {
    switch (state.outcome) {
      case ChatMessageAccepted():
        _input.clear();
      case ChatProblem(:final message):
        setState(() => _problem = message);
      case ChatListUpdated() || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final DiscussionChatState(:access, :isSending, :isPinning) = widget.state;
    final scheme = Theme.of(context).colorScheme;
    final space =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return BlocListener<DiscussionChatBloc, DiscussionChatState>(
      listenWhen: (before, now) => before.outcome != now.outcome,
      listener: _onOutcome,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(problem, style: TextStyle(color: scheme.error)),
              ),
            Row(
              children: [
                if (access.canPin)
                  IconButton(
                    tooltip: 'Pin message',
                    isSelected: isPinning,
                    onPressed: () => context.read<DiscussionChatBloc>().add(
                      const ChatPinToggled(),
                    ),
                    icon: Icon(
                      Icons.push_pin_outlined,
                      color: isPinning ? scheme.primary : null,
                    ),
                  ),
                // Stays open while sending, so the keyboard does not jump.
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: space < 260 ? 1 : 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration(context),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send',
                  onPressed: isSending ? null : _send,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(48),
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: AppColor.white,
                  ),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
