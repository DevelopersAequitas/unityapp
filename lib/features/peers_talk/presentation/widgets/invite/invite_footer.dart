import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/invite_peers_bloc.dart';
import '../../bloc/invite_peers_event.dart';
import '../../bloc/invite_peers_state.dart';
import '../../discussion_action_style.dart';

class InviteFooter extends StatelessWidget {
  const InviteFooter(this.state, {super.key});
  final InvitePeersState state;

  @override
  Widget build(BuildContext context) {
    final count = state.chosenIds.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count > 0)
          const Text('Also sends a one-to-one chat invitation from you.'),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: discussionActionStyle,
            onPressed: count == 0 || state.isSending
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    context.read<InvitePeersBloc>().add(
                      const InvitePeersSubmitted(),
                    );
                  },
            child: Text(state.isSending ? 'Sending…' : 'Invite ($count)'),
          ),
        ),
      ],
    );
  }
}
