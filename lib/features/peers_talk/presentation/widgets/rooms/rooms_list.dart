import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../bloc/discussion_action_bloc.dart';
import '../../bloc/discussion_action_event.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';
import '../../bloc/discussion_rooms_state.dart';
import '../discussion_loader.dart';
import '../global_room_card.dart';
import 'room_card.dart';
import 'room_filters.dart';
import 'rooms_empty.dart';

class RoomsList extends StatelessWidget {
  const RoomsList(this.state, {super.key, required this.isBusy});
  final DiscussionRoomsState state;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscussionRoomsBloc>();
    final error = state.error;
    return RefreshIndicator(
      onRefresh: () {
        final done = bloc.stream.firstWhere(
          (next) => !next.isLoading,
          orElse: () => bloc.state,
        );
        bloc.add(const DiscussionRoomsRequested());
        return done;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width >= 600 ? 24 : 16,
          vertical: 8,
        ),
        children: [
          if (state.global case final global?) _globalCard(context, global),
          const SizedBox(height: 4),
          RoomFilters(state.filter),
          const SizedBox(height: 8),
          for (final room in state.rooms)
            RoomCard(
              room,
              key: _key(room),
              onTap: isBusy ? null : () => _open(context, room),
              onJoin: isBusy
                  ? null
                  : () => context.read<DiscussionActionBloc>().add(
                      DiscussionEnterRequested(room.id, start: false),
                    ),
            ),
          if (state.isLoading) const DiscussionLoader(cards: true),
          if (error != null) ...[
            Text(error),
            TextButton(
              onPressed: () => bloc.add(const DiscussionRoomsRequested()),
              child: const Text('Retry'),
            ),
          ] else if (!state.isLoading &&
              state.rooms.isEmpty &&
              state.cursor == null)
            RoomsEmpty(filter: state.filter, search: state.search),
          if (state.cursor != null && !state.isLoading)
            TextButton(
              onPressed: () =>
                  bloc.add(const DiscussionRoomsRequested(more: true)),
              child: const Text('Show more GDs'),
            ),
        ],
      ),
    );
  }

  ValueKey<String> _key(DiscussionRoomEntity room) =>
      ValueKey('group-discussion-room-${room.id}');

  void _open(BuildContext context, DiscussionRoomEntity room) => context
      .read<DiscussionActionBloc>()
      .add(DiscussionDetailsRequested(room.id));

  Widget _globalCard(BuildContext context, DiscussionRoomEntity room) =>
      GlobalRoomCard(
        key: _key(room),
        status: room.isOpen && !room.isLive
            ? 'Open'
            : roomTimeLabel(context, room),
        live: room.isLive,
        joinable: room.isOpen,
        peopleCount: room.isLive ? room.peopleCount : 0,
        onTap: isBusy || room.isOpen ? null : () => _open(context, room),
        onJoin: isBusy || !room.isOpen
            ? null
            : () => context.read<DiscussionActionBloc>().add(
                GlobalDiscussionJoinRequested(room),
              ),
      );
}
