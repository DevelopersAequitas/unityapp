import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/invite_peers_state.dart';
import '../../bloc/peer_search_bloc.dart';
import '../../bloc/peer_search_event.dart';
import '../../bloc/peer_search_state.dart';
import '../discussion_loader.dart';

class InviteHeader extends StatelessWidget {
  const InviteHeader(
    this.state, {
    super.key,
    required this.search,
    required this.hasPeers,
  });
  final InvitePeersState state;
  final PeerSearchState search;
  final bool hasPeers;

  @override
  Widget build(BuildContext context) {
    final error = search.hasFailed
        ? 'We couldn’t load Peers. Search again.'
        : state.status == InvitePeersStatus.error
        ? state.message
        : search.notice ?? '';
    return Column(
      children: [
        Text('Add Peers', style: Theme.of(context).textTheme.titleLarge),
        TextField(
          enabled: !state.isSending,
          onChanged: (value) =>
              context.read<PeerSearchBloc>().add(PeerSearchChanged(value)),
          decoration: const InputDecoration(
            hintText: 'Search Peers',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        if (error.isNotEmpty)
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (search.isSearching)
          const Padding(
            padding: EdgeInsets.all(8),
            child: DiscussionProgress('Searching Peers…'),
          )
        else if (!hasPeers && error.isEmpty)
          const Text('No new Peers found.'),
      ],
    );
  }
}
