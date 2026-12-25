import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/discussion_room_entity.dart';
import '../../../domain/entities/discussion_rooms_page_entity.dart';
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
          for (final (title, rooms) in _sections) ...[
            if (title != null) _heading(context, title),
            for (final room in rooms) _card(context, room),
          ],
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

  /// Live first, then planned, then the ones nobody has started. A filter that
  /// already names one of these needs no heading.
  List<(String?, List<DiscussionRoomEntity>)> get _sections {
    final filter = state.filter;
    if (filter == DiscussionRoomFilter.live ||
        filter == DiscussionRoomFilter.upcoming) {
      return [(null, state.rooms)];
    }
    bool planned(DiscussionRoomEntity room) => room.status == 'scheduled';
    return [
      ('Happening now', state.rooms.where((r) => r.isLive).toList()),
      ('Planned', state.rooms.where(planned).toList()),
      (
        'Waiting for the host',
        state.rooms.where((r) => !r.isLive && !planned(r)).toList(),
      ),
    ].where((section) => section.$2.isNotEmpty).toList();
  }

  Widget _heading(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: AppTypography.titleMedium.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  );

  Widget _card(BuildContext context, DiscussionRoomEntity room) => RoomCard(
    room,
    key: _key(room),
    onTap: isBusy ? null : () => _open(context, room),
    onJoin: isBusy
        ? null
        : () => context.read<DiscussionActionBloc>().add(
            DiscussionEnterRequested(room.id, start: false),
          ),
  );

  ValueKey<String> _key(DiscussionRoomEntity room) =>
      ValueKey('group-discussion-room-${room.id}');

  void _open(BuildContext context, DiscussionRoomEntity room) => context
      .read<DiscussionActionBloc>()
      .add(DiscussionDetailsRequested(room.id));

  bool _hasPeers(DiscussionRoomEntity room) =>
      room.isLive && room.peopleCount > 0;

  Widget _globalCard(BuildContext context, DiscussionRoomEntity room) =>
      GlobalRoomCard(
        key: _key(room),
        // It can stay open with nobody in it, which is not worth calling live.
        status: room.isOpen && !_hasPeers(room)
            ? 'Open'
            : roomTimeLabel(context, room),
        live: _hasPeers(room),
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
