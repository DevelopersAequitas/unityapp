import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/discussion_rooms_page_entity.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';
import '../../discussion_colors.dart';

class RoomsEmpty extends StatelessWidget {
  const RoomsEmpty({super.key, required this.filter, required this.search});
  final DiscussionRoomFilter filter;
  final String search;

  @override
  Widget build(BuildContext context) {
    final (title, hint) = search.isNotEmpty
        ? ('No GD found', 'Try another topic.')
        : switch (filter) {
            DiscussionRoomFilter.live => (
              'No GD is live right now',
              'Start one!',
            ),
            DiscussionRoomFilter.upcoming => (
              'No GDs planned yet',
              'Pick a time and invite Peers.',
            ),
            DiscussionRoomFilter.mine => (
              'You have no GDs yet',
              'Past ones are in History.',
            ),
            DiscussionRoomFilter.industry => (
              'No GDs in your industry yet',
              'Be the first.',
            ),
            DiscussionRoomFilter.circles => (
              'No circle GDs yet',
              'Explore all GDs while you wait.',
            ),
            DiscussionRoomFilter.chapter => (
              'No chapter GDs yet',
              'Explore all GDs while you wait.',
            ),
            DiscussionRoomFilter.all => (
              'No other GDs yet',
              'Tap Start a GD to begin.',
            ),
          };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        children: [
          Icon(
            Icons.forum_outlined,
            size: 24,
            color: DiscussionColors.of(context).muted,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(hint, textAlign: TextAlign.center),
          if (filter != DiscussionRoomFilter.all && search.isEmpty)
            TextButton(
              onPressed: () => context.read<DiscussionRoomsBloc>().add(
                const DiscussionRoomsFilterSelected(DiscussionRoomFilter.all),
              ),
              child: const Text('Explore all GDs'),
            ),
        ],
      ),
    );
  }
}
