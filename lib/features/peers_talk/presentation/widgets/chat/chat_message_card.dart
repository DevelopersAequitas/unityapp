import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_chat_bloc.dart';
import '../../bloc/discussion_chat_event.dart';
import '../../../domain/entities/discussion_chat_entity.dart';
import '../../discussion_colors.dart';

class ChatMessageCard extends StatelessWidget {
  const ChatMessageCard(this.message, {super.key, required this.isBusy});
  final ChatMessageEntity message;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: colors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (message.isPinned)
                  const Icon(Icons.push_pin_outlined, size: 20),
                Expanded(
                  child: Text(
                    message.author,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(message.text),
            if (message.id case final id?)
              Wrap(
                spacing: 8,
                children: [
                  for (final emoji in const ['👏', '❤️', '💡', '👍'])
                    ActionChip(
                      backgroundColor: message.myReactions.contains(emoji)
                          ? colors.accentFill
                          : null,
                      label: Text('$emoji ${message.reactions[emoji] ?? 0}'),
                      onPressed: isBusy
                          ? null
                          : () => context.read<DiscussionChatBloc>().add(
                              ChatReactionToggled(id, emoji),
                            ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
