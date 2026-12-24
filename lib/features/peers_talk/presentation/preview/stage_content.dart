part of '../peers_talk.dart';

extension _StageContent on _StageState {
  List<Widget> stageContent(BuildContext context) {
    final stage = participants.where((i) => role(i) != _Role.listener);
    final audience = participants.where((i) => role(i) == _Role.listener);
    return [
      if (joined && m.role == _Role.host)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Raised hands · ${r.hands.length}'),
          subtitle: const Text('Select a peer to manage their request'),
          trailing: const Icon(Icons.pan_tool_outlined),
        ),
      if (joined && m.role == _Role.host)
        for (final id in r.hands)
          ActionChip(label: Text(_people[id].$1), onPressed: () => profile(id)),
      const SizedBox(height: 12),
      Text(
        'On stage · ${stage.length}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceEvenly,
          runSpacing: 16,
          children: stage.map(peer).toList(),
        ),
      ),
      const Divider(height: 32),
      Text(
        'Just Listening · ${audience.length}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Wrap(
        spacing: 8,
        runSpacing: 12,
        alignment: WrapAlignment.spaceEvenly,
        children: audience.map(peer).toList(),
      ),
      if (joined && r.chatAllowed && r.messages.isEmpty)
        Card(
          elevation: 0,
          child: ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: const Text('Introduce your business'),
            subtitle: const Text('What connection would help you today?'),
            onTap: chat,
          ),
        ),
      if (r.reaction.isNotEmpty) Text('You reacted ${r.reaction}'),
      if (r.messages.isNotEmpty) Text('You · ${r.messages.last.$2}'),
    ];
  }
}
