import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../discussion_colors.dart';
import '../peer_avatar.dart';

/// One message: the photo, then the name and the words together.
class ChatLine extends StatelessWidget {
  const ChatLine({
    super.key,
    required this.author,
    required this.text,
    this.photoUrl,
    this.isPinned = false,
    this.maxLines,
    this.trailing,
  });

  final String author, text;
  final String? photoUrl;
  final bool isPinned;
  final int? maxLines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PeerAvatar(name: author, photoUrl: photoUrl, radius: 16),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(
              TextSpan(
                children: [
                  if (isPinned)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.push_pin_outlined,
                          size: 20,
                          color: colors.muted,
                          semanticLabel: 'Pinned',
                        ),
                      ),
                    ),
                  TextSpan(
                    text: '$author  ',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  TextSpan(text: text),
                ],
              ),
              maxLines: maxLines,
              overflow: maxLines == null ? null : TextOverflow.ellipsis,
              style: AppTypography.bodyLarge.copyWith(color: colors.ink),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
