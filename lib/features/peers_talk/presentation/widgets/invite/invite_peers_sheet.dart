import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/invite_peers_bloc.dart';
import '../../bloc/invite_peers_event.dart';
import '../../bloc/invite_peers_state.dart';
import '../../bloc/peer_search_bloc.dart';
import '../../bloc/peer_search_event.dart';
import '../../bloc/peer_search_state.dart';
import '../../discussion_sheet.dart';
import 'invite_footer.dart';
import 'invite_header.dart';
import 'invite_results.dart';

/// Returns a message for the user once the invitations are sent.
Future<String?> showInvitePeersSheet(
  BuildContext context, {
  required InvitePeersBloc Function() createInvites,
  required PeerSearchBloc Function() createSearch,
}) => discussionSheet<String>(
  context: context,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => createInvites()..add(const InvitePeersStarted()),
      ),
      BlocProvider(
        create: (_) => createSearch()..add(const PeerSearchChanged('')),
      ),
    ],
    child: const InvitePeersSheet(),
  ),
);

class InvitePeersSheet extends StatelessWidget {
  const InvitePeersSheet({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<InvitePeersBloc, InvitePeersState>(
        listenWhen: (before, now) =>
            before.status != now.status && now.status == InvitePeersStatus.sent,
        listener: (context, state) => Navigator.pop(context, state.message),
        builder: (context, state) => state.access.canInvite
            ? FractionallySizedBox(heightFactor: .92, child: _content(state))
            : const ListTile(
                title: Text(
                  'Only the host can invite Peers to an invite-only GD.',
                ),
              ),
      );

  Widget _content(InvitePeersState state) =>
      BlocBuilder<PeerSearchBloc, PeerSearchState>(
        builder: (context, search) => LayoutBuilder(
          builder: (context, constraints) {
            final peers = state.visible(search.results);
            final compact =
                constraints.maxHeight <
                160 + MediaQuery.textScalerOf(context).scale(60);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: InviteHeader(
                            state,
                            search: search,
                            hasPeers: peers.isNotEmpty,
                          ),
                        ),
                        InviteResults(state, peers: peers),
                        if (compact)
                          SliverToBoxAdapter(child: InviteFooter(state)),
                      ],
                    ),
                  ),
                  if (!compact) InviteFooter(state),
                ],
              ),
            );
          },
        ),
      );
}
