import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/peer_search_bloc.dart';
import '../../bloc/peer_search_event.dart';
import '../../bloc/peer_search_state.dart';
import '../../discussion_colors.dart';
import 'guest_card.dart';

/// Search results, without the Peers already in [guestIds].
class PeerSearchResults extends StatelessWidget {
  const PeerSearchResults({super.key, required this.guestIds});
  final Set<String> guestIds;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PeerSearchBloc, PeerSearchState>(
        builder: (context, state) {
          final peers = [
            for (final peer in state.results)
              if (!guestIds.contains(peer.id)) peer,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.hasFailed)
                TextButton.icon(
                  onPressed: () => context.read<PeerSearchBloc>().add(
                    PeerSearchSubmitted(state.query),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'We couldn’t load Peers. Tap to try again.',
                  ),
                ),
              if (state.status == PeerSearchStatus.success && peers.isEmpty)
                _NoPeers(state.notice ?? 'No matching Peers found.'),
              if (peers.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 4),
                  child: Text(
                    'Search results',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    primary: false,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    physics: const ClampingScrollPhysics(),
                    itemCount: peers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (_, index) => GuestCard(peers[index]),
                  ),
                ),
              ],
            ],
          );
        },
      );
}

class _NoPeers extends StatelessWidget {
  const _NoPeers(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final muted = DiscussionColors.of(context).muted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Icon(Icons.person_search_outlined, color: muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: muted)),
          ),
        ],
      ),
    );
  }
}
