import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/discussion_rooms_page_entity.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';
import '../discussion_choice_chip.dart';

class RoomFilters extends StatelessWidget {
  const RoomFilters(this.selected, {super.key});
  final DiscussionRoomFilter selected;

  static String _label(DiscussionRoomFilter filter) => switch (filter) {
    DiscussionRoomFilter.all => 'All',
    DiscussionRoomFilter.live => 'Live now',
    DiscussionRoomFilter.upcoming => 'Coming up',
    DiscussionRoomFilter.mine => 'My GDs',
    DiscussionRoomFilter.industry => 'My industry',
    DiscussionRoomFilter.circles => 'My circles',
    DiscussionRoomFilter.chapter => 'Chapter GDs',
  };

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      spacing: 8,
      children: [
        for (final filter in [
          DiscussionRoomFilter.all,
          DiscussionRoomFilter.live,
          DiscussionRoomFilter.upcoming,
          DiscussionRoomFilter.mine,
          DiscussionRoomFilter.industry,
          if (selected == DiscussionRoomFilter.chapter) selected,
        ])
          DiscussionChoiceChip(
            label: _label(filter),
            selected: selected == filter,
            onTap: () => context.read<DiscussionRoomsBloc>().add(
              DiscussionRoomsFilterSelected(filter),
            ),
          ),
      ],
    ),
  );
}
