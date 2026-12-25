import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/discussion_chat_entity.dart';
import '../../bloc/discussion_chat_bloc.dart';
import '../../bloc/discussion_chat_event.dart';
import '../../discussion_colors.dart';
import '../../discussion_sheet.dart';
import 'chat_line.dart';

/// A message with its like. Holding it offers the other reactions.
class ChatMessageCard extends StatelessWidget {
  const ChatMessageCard(this.message, {super.key});
  final ChatMessageEntity message;

  static const _like = '❤️', _others = ['👏', '💡', '👍'];

  void _react(BuildContext context, String emoji) {
    final id = message.id;
    if (id == null) return;
    context.read<DiscussionChatBloc>().add(ChatReactionToggled(id, emoji));
  }

  Future<void> _choose(BuildContext context) async {
    final emoji = await discussionSheet<String>(
      context: context,
      builder: (sheet) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final emoji in const [_like, ..._others])
            TextButton(
              onPressed: () => Navigator.pop(sheet, emoji),
              child: Text(emoji, style: AppTypography.displayMedium),
            ),
        ],
      ),
    );
    if (emoji != null && context.mounted) _react(context, emoji);
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final used = _others.where((e) => (message.reactions[e] ?? 0) > 0);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onLongPress: message.id == null ? null : () => _choose(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChatLine(
              author: message.author,
              text: message.text,
              photoUrl: message.photoUrl,
              isPinned: message.isPinned,
              trailing: message.id == null ? null : _likeButton(context),
            ),
            if (used.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: Text(
                  used.map((e) => '$e ${message.reactions[e]}').join('   '),
                  style: AppTypography.bodySmall.copyWith(color: colors.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _likeButton(BuildContext context) {
    final isLiked = message.myReactions.contains(_like);
    final count = message.reactions[_like] ?? 0;
    final color = isLiked
        ? AppColor.primaryPink
        : DiscussionColors.of(context).muted;
    return Semantics(
      button: true,
      label: isLiked ? 'Unlike' : 'Like',
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => _react(context, _like),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 32),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 20,
                color: color,
              ),
              if (count > 0) ...[
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: AppTypography.bodySmall.copyWith(color: color),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
