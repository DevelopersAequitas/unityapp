import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/shared_item_entity.dart';

enum ShareChoice { post, chat }

/// Shows what was shared, and the two places it can go.
class ShareChoiceSheet extends StatelessWidget {
  const ShareChoiceSheet(this.item, {super.key});
  final SharedItemEntity item;

  static Future<ShareChoice?> show(
    BuildContext context,
    SharedItemEntity item,
  ) => showModalBottomSheet<ShareChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ShareChoiceSheet(item),
  );

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share on Peers',
              style: AppTypography.titleMedium.copyWith(color: ink),
            ),
            const SizedBox(height: 12),
            _preview(context),
            const SizedBox(height: 16),
            if (item.canPost)
              _option(
                context,
                Icons.edit_note_outlined,
                'Create a post',
                'Share it with all Peers',
                ShareChoice.post,
              ),
            _option(
              context,
              Icons.chat_bubble_outline_rounded,
              'Send in chat',
              'Choose one Peer',
              ShareChoice.chat,
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final path = item.path;
    final icon = Icon(switch (item.kind) {
      SharedItemKind.text => Icons.notes_rounded,
      SharedItemKind.image => Icons.image_outlined,
      SharedItemKind.video => Icons.videocam_outlined,
      SharedItemKind.file => Icons.description_outlined,
    }, color: muted);
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 64,
            height: 64,
            color: AppColor.primaryBlue.withValues(alpha: .1),
            child: path != null && item.kind == SharedItemKind.image
                ? Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    cacheWidth: 256,
                    errorBuilder: (_, _, _) => icon,
                  )
                : icon,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            item.text.isNotEmpty
                ? item.text
                : path?.split(Platform.pathSeparator).last ?? '',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyLarge.copyWith(color: muted),
          ),
        ),
      ],
    );
  }

  Widget _option(
    BuildContext context,
    IconData icon,
    String title,
    String detail,
    ShareChoice choice,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        leading: Icon(icon, color: AppColor.primaryBlue),
        title: Text(
          title,
          style: AppTypography.titleMedium.copyWith(color: scheme.onSurface),
        ),
        subtitle: Text(
          detail,
          style: AppTypography.bodySmall.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.pop(context, choice),
      ),
    );
  }
}
