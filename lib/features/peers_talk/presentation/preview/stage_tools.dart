part of '../peers_talk.dart';

extension _StageTools on _StageState {
  Widget stageTools(BuildContext context) {
    final raised = r.hands.contains(_me);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (r.chatAllowed)
          IconButton.filledTonal(
            tooltip: 'Discussion chat',
            onPressed: chat,
            icon: const Icon(Icons.chat_bubble_outline),
          ),
        IconButton.filledTonal(
          tooltip: 'React',
          onPressed: () async {
            final emoji = await menu('React', ['👏', '❤️', '💡', '👍']);
            if (emoji != null && mounted) {
              change(() => r.reaction = emoji);
            }
          },
          icon: const Icon(Icons.favorite_border),
        ),
        if (m.role == _Role.listener && r.handAllowed)
          OutlinedButton.icon(
            onPressed: () => change(() {
              if (raised) {
                r.hands.remove(_me);
              } else {
                r.hands.add(_me);
              }
            }),
            icon: const Icon(Icons.pan_tool_outlined),
            label: Text(raised ? 'Lower hand' : 'Raise hand'),
          ),
        if (m.role != _Role.listener)
          OutlinedButton.icon(
            onPressed: () => change(() => m.mic = !m.mic),
            icon: Icon(
              m.mic ? Icons.mic_none_outlined : Icons.mic_off_outlined,
            ),
            label: Text(m.mic ? 'Mute' : 'Unmute'),
          ),
      ],
    );
  }
}
