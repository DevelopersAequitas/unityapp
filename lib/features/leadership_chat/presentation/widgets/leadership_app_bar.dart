import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_bloc.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_event.dart';
import 'package:unity/features/leadership_chat/presentation/bloc/leadership_chat_state.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
// removed SharedAppBar import

class LeadershipAppBar extends StatelessWidget implements PreferredSizeWidget {
  final CircleModel circle;
  final bool isSelectionMode;
  final int selectedCount;

  const LeadershipAppBar({
    super.key,
    required this.circle,
    required this.isSelectionMode,
    required this.selectedCount,
  });

  @override
  Widget build(BuildContext context) {
    return SharedAppBar(
      centerTitle: false,
      title: isSelectionMode
          ? Text(
              '$selectedCount selected',
              style: AppTypography.bodyLarge.semiBold,
            )
          : _AppBarTitle(circle: circle),
      actions: [
        if (isSelectionMode)
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColor.error,
            ),
            onPressed: () => _showDeleteOptions(context),
          ),
      ],
    );
  }

  void _showDeleteOptions(BuildContext context) {
    final state = context.read<LeadershipChatBloc>().state;
    if (state is! LeadershipChatLoaded) return;

    final bool allMine = state.messages
        .where((m) => state.selectedMessageIds.contains(m.id))
        .every((m) => m.isMine);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColor.error),
              title: const Text('Delete for me'),
              onTap: () {
                context.read<LeadershipChatBloc>().add(
                  DeleteLeadershipMessagesEvent(
                    state.selectedMessageIds.toList(),
                    forEveryone: false,
                  ),
                );
                Navigator.pop(bottomContext);
              },
            ),
            if (allMine)
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppColor.error,
                ),
                title: const Text('Delete for everyone'),
                onTap: () {
                  context.read<LeadershipChatBloc>().add(
                    DeleteLeadershipMessagesEvent(
                      state.selectedMessageIds.toList(),
                      forEveryone: true,
                    ),
                  );
                  Navigator.pop(bottomContext);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _AppBarTitle extends StatelessWidget {
  final CircleModel circle;
  const _AppBarTitle({required this.circle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(circle.name, style: AppTypography.bodyMedium.semiBold),
              Text(
                'Leadership Chat',
                style: AppTypography.captionSmall.withColor(
                  AppColor.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
