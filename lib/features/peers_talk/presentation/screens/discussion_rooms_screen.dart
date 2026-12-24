import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/widgets/activity_limit_note.dart';
import '../bloc/discussion_action_bloc.dart';
import '../bloc/discussion_creation_bloc.dart';
import '../bloc/discussion_rooms_bloc.dart';
import '../bloc/discussion_rooms_event.dart';
import '../bloc/discussion_rooms_state.dart';
import '../discussion_action_style.dart';
import '../widgets/discussion_loader.dart';
import '../widgets/rooms/room_details_flow.dart';
import '../widgets/rooms/rooms_app_bar.dart';
import '../widgets/rooms/rooms_effects.dart';
import '../widgets/rooms/rooms_list.dart';

class DiscussionRoomsScreen extends StatelessWidget {
  const DiscussionRoomsScreen({
    super.key,
    required this.openDiscussion,
    required this.openForm,
    required this.onHistory,
  });

  /// Shows the discussion the user has just entered.
  final void Function(BuildContext context) openDiscussion;
  final OpenDiscussionForm openForm;
  final VoidCallback? onHistory;

  /// Asks for an upgrade before the form, not after it is filled in.
  Future<void> _start(BuildContext context) async {
    final rooms = context.read<DiscussionRoomsBloc>();
    final allowed = await ActivityLimitsService.instance.allowOrUpgrade(
      'group_discussion.create',
    );
    if (allowed && !rooms.isClosed) {
      rooms.add(const DiscussionRoomsFormRequested());
    }
  }

  @override
  Widget build(BuildContext context) => RoomsEffects(
    openDiscussion: openDiscussion,
    openForm: openForm,
    child: BlocBuilder<DiscussionRoomsBloc, DiscussionRoomsState>(
      builder: (context, state) {
        final action = context.select((DiscussionActionBloc b) => b.state);
        final isCreating = context.select(
          (DiscussionCreationBloc b) => b.state.isBusy,
        );
        final isBusy = state.isPreparingForm || action.isBusy || isCreating;
        return Scaffold(
          appBar: RoomsAppBar(onHistory: onHistory),
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                RoomsList(state, isBusy: isBusy),
                if (isBusy && ModalRoute.isCurrentOf(context) == true)
                  Positioned.fill(
                    child: DiscussionBusyOverlay(
                      isCreating ? 'Setting up your GD…' : action.label,
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ActivityLimitNote('group_discussion.create'),
                  FilledButton.icon(
                    style: discussionActionStyle,
                    onPressed: isBusy ? null : () => _start(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Start a GD'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
