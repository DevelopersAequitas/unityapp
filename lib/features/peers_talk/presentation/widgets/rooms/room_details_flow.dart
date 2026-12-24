import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/discussion_draft_entity.dart';
import '../../../domain/entities/discussion_failure.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../bloc/discussion_action_bloc.dart';
import '../../bloc/discussion_action_event.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';
import '../../bloc/discussion_rooms_state.dart';
import '../../confirm_discussion.dart';
import '../../share_discussion.dart';
import 'room_details_sheet.dart';

typedef OpenDiscussionForm =
    Future<DiscussionDraftEntity?> Function(
      BuildContext context,
      DiscussionRoomsState state, {
      DiscussionRoomEntity? existing,
    });

/// Shows [room] and passes on whatever the user picks.
Future<void> showRoomDetails(
  BuildContext context,
  DiscussionRoomEntity room, {
  required OpenDiscussionForm openForm,
}) async {
  final rooms = context.read<DiscussionRoomsBloc>();
  final actions = context.read<DiscussionActionBloc>();
  final action = await showRoomDetailsSheet(
    context,
    room,
    hosted: rooms.state.hostedIds.contains(room.id),
  );
  if (!context.mounted || action == null) return;
  DiscussionActionEvent? event;
  switch (action) {
    case RoomDetailsAction.share:
      try {
        await shareDiscussion(id: room.id, name: room.name);
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(discussionErrorMessage(error))));
        return;
      }
    case RoomDetailsAction.edit:
      final draft = await openForm(context, rooms.state, existing: room);
      if (draft != null) event = DiscussionUpdateSubmitted(room, draft);
    case RoomDetailsAction.cancel:
      if (await confirmDiscussion(context, 'Cancel this GD for everyone?')) {
        event = DiscussionCancelRequested(room.id);
      }
    case RoomDetailsAction.reminder:
      event = DiscussionReminderToggled(room);
    case RoomDetailsAction.join || RoomDetailsAction.start:
      event = DiscussionEnterRequested(
        room.id,
        start: action == RoomDetailsAction.start,
      );
  }
  if (!context.mounted) return;
  // The bloc reloads the list once the change is saved.
  if (event != null) {
    actions.add(event);
  } else {
    rooms.add(const DiscussionRoomsRequested());
  }
}
