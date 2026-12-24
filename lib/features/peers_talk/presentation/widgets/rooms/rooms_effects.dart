import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/discussion_action_bloc.dart';
import '../../bloc/discussion_action_event.dart';
import '../../bloc/discussion_action_state.dart';
import '../../bloc/discussion_creation_bloc.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';
import '../../bloc/discussion_rooms_signal.dart';
import '../../bloc/discussion_rooms_state.dart';
import 'room_details_flow.dart';

/// Runs the one-off work the blocs ask for: messages, sheets and navigation.
class RoomsEffects extends StatelessWidget {
  const RoomsEffects({
    super.key,
    required this.openDiscussion,
    required this.openForm,
    required this.child,
  });
  final void Function(BuildContext context) openDiscussion;
  final OpenDiscussionForm openForm;
  final Widget child;

  void _message(BuildContext context, String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  void _reload(BuildContext context) =>
      context.read<DiscussionRoomsBloc>().add(const DiscussionRoomsRequested());

  Future<void> _onSignal(
    BuildContext context,
    DiscussionRoomsState state,
  ) async {
    switch (state.signal) {
      case null:
        break;
      case DiscussionRoomsNotice(:final message):
        _message(context, message);
      case DiscussionRoomsLinkReady(:final roomId):
        context.read<DiscussionActionBloc>().add(
          DiscussionDetailsRequested(roomId),
        );
      case DiscussionRoomsFormReady():
        final creation = context.read<DiscussionCreationBloc>();
        final draft = await openForm(context, state);
        if (draft != null && !creation.isClosed) {
          creation.add(DiscussionDraftSubmitted(draft));
        }
    }
  }

  void _onEffect(BuildContext context, DiscussionActionState state) {
    switch (state.effect) {
      case null:
        break;
      case DiscussionMessageEffect(:final message, :final reload):
        _message(context, message);
        if (reload) _reload(context);
      case DiscussionChangedEffect():
        _reload(context);
      case DiscussionDetailsEffect(:final room):
        showRoomDetails(context, room, openForm: openForm);
      case DiscussionEnteredEffect(:final message, :final reload):
        if (message != null) _message(context, message);
        openDiscussion(context);
        if (reload) _reload(context);
      case DiscussionCreatedEffect(
        :final roomId,
        :final message,
        :final scheduled,
      ):
        context.read<DiscussionRoomsBloc>().add(
          DiscussionRoomsRoomCreated(roomId, scheduled: scheduled),
        );
        _message(context, message);
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<DiscussionRoomsBloc, DiscussionRoomsState>(
        listener: _onSignal,
      ),
      BlocListener<DiscussionActionBloc, DiscussionActionState>(
        listener: _onEffect,
      ),
      BlocListener<DiscussionCreationBloc, DiscussionActionState>(
        listener: _onEffect,
      ),
    ],
    child: child,
  );
}
