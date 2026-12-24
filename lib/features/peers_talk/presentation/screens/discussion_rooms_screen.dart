import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  @override
  Widget build(BuildContext context) => RoomsEffects(
    openDiscussion: openDiscussion,
    openForm: openForm,
    child: BlocBuilder<DiscussionRoomsBloc, DiscussionRoomsState>(
      builder: (context, state) {
        final isBusy =
            state.isPreparingForm ||
            context.select((DiscussionActionBloc bloc) => bloc.state.isBusy) ||
            context.select((DiscussionCreationBloc bloc) => bloc.state.isBusy);
        return Scaffold(
          appBar: RoomsAppBar(onHistory: onHistory),
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                RoomsList(state, isBusy: isBusy),
                if (isBusy &&
                    !state.isLoading &&
                    ModalRoute.isCurrentOf(context) == true)
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: DiscussionProgress('Please wait…'),
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                style: discussionActionStyle,
                onPressed: isBusy
                    ? null
                    : () => context.read<DiscussionRoomsBloc>().add(
                        const DiscussionRoomsFormRequested(),
                      ),
                icon: const Icon(Icons.add),
                label: const Text('Start a GD'),
              ),
            ),
          ),
        );
      },
    ),
  );
}
