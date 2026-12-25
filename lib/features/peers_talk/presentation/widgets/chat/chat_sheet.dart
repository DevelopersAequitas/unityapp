import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/discussion_chat_bloc.dart';
import '../../bloc/discussion_chat_event.dart';
import '../../bloc/discussion_chat_state.dart';
import '../../discussion_colors.dart';
import 'chat_composer.dart';
import 'chat_list.dart';

/// The chat over the call, so the room stays in sight behind it.
class ChatSheet extends StatelessWidget {
  const ChatSheet({super.key});

  static Future<void> show(
    BuildContext context,
    DiscussionChatBloc Function() createBloc,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => BlocProvider(
      create: (_) => createBloc()..add(const ChatStarted()),
      child: const ChatSheet(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return LayoutBuilder(
      builder: (context, bounds) {
        final free = math.max(0.0, bounds.maxHeight - keyboard);
        // With the keyboard up, all the room left is needed.
        final height = keyboard > 0 ? free : free * .8;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: SizedBox(
            height: height,
            child: SafeArea(
              top: false,
              child: BlocBuilder<DiscussionChatBloc, DiscussionChatState>(
                builder: (context, state) => !state.access.isAvailable
                    ? const Center(child: Text('GD chat isn’t available.'))
                    : Column(
                        children: [
                          if (height >= 240) _header(context),
                          Expanded(child: ChatList(state)),
                          ChatComposer(state),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Column(
      children: [
        const SizedBox(height: 8),
        const SheetHandle(),
        Row(
          children: [
            IconButton(
              tooltip: 'Close chat',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
            Expanded(
              child: Text(
                'Room chat',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(color: colors.ink),
              ),
            ),
            // Balances the button, so the title sits in the middle.
            const SizedBox(width: 48),
          ],
        ),
      ],
    );
  }
}

/// The short line that says a panel can be dragged.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 4,
    decoration: BoxDecoration(
      color: DiscussionColors.of(context).skeleton,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
