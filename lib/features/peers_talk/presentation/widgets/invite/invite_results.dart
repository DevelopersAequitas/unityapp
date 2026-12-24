import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/invite_peers_bloc.dart';
import '../../bloc/invite_peers_event.dart';
import '../../bloc/invite_peers_state.dart';
import '../../../../peers/domain/entities/peer_entity.dart';
import '../../../../peers/presentation/widgets/peer_card.dart';

class InviteResults extends StatelessWidget {
  const InviteResults(this.state, {super.key, required this.peers});
  final InvitePeersState state;
  final List<PeerEntity> peers;

  @override
  Widget build(BuildContext context) => SliverList.builder(
    itemCount: peers.length,
    itemBuilder: (context, index) {
      final peer = peers[index];
      void toggle() =>
          context.read<InvitePeersBloc>().add(InvitePeerToggled(peer));
      return Row(
        children: [
          Expanded(
            child: PeerCard(
              peer: peer,
              margin: const EdgeInsets.symmetric(vertical: 4),
              showActions: false,
              onTap: toggle,
              onBookmark: () {},
            ),
          ),
          Checkbox(
            value: state.selected.containsKey(peer.id),
            onChanged: state.isSending ? null : (_) => toggle(),
          ),
        ],
      );
    },
  );
}
