part of '../live_rooms.dart';

extension _StageActions on _LiveStageState {
  List<Widget> stageActions(BuildContext context) => [
    if (!t.globalRoom && t.room?['scope']?.toString() == 'public')
      IconButton(
        tooltip: 'Share GD',
        icon: const Icon(Icons.share_outlined),
        onPressed: () => perform(
          () => shareDiscussion(
            id: segment(t.room!['id']),
            name: t.room!['name']?.toString() ?? 'Group Discussion',
          ),
        ),
      ),
    if (t.canInvitePeers)
      IconButton(
        tooltip: 'Add Peers',
        icon: const Icon(Icons.person_add_alt_1_outlined),
        onPressed: () async {
          final message = await showInvitePeersSheet(
            context,
            createInvites: () => createInvitePeersBloc(t),
            createSearch: () => createInviteSearchBloc(t),
          );
          if (context.mounted && message != null && t.session == session) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }
        },
      ),
    if (t.chatAllowed)
      IconButton(
        tooltip: 'GD chat',
        icon: const Icon(Icons.chat_bubble_outline),
        onPressed: () => Navigator.push(
          context,
          DiscussionChatScreen.route(() => createDiscussionChatBloc(t)),
        ),
      ),
  ];
}
