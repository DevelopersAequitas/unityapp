part of '../peers_talk.dart';

extension _HostScope on _HostState {
  List<Widget> hostScope(BuildContext context) => [
    Text('Industry', style: Theme.of(context).textTheme.titleMedium),
    Wrap(
      spacing: 8,
      children: [
        for (final c in _topics)
          DiscussionChoiceChip(
            label: c,
            selected: category == c,
            onTap: () => refreshView(() => category = c),
          ),
      ],
    ),
    const SizedBox(height: 12),
    Text('Who can join?', style: Theme.of(context).textTheme.titleMedium),
    Wrap(
      spacing: 8,
      children: [
        for (final c in _scopes)
          DiscussionChoiceChip(
            label: c,
            selected: scope == c,
            onTap: () => refreshView(() {
              scope = c;
              if (scope != 'Private') roles.clear();
            }),
          ),
      ],
    ),
    if (scope == 'Circle')
      const Text('Manufacturing Circle')
    else if (scope == 'Chapter')
      const Text('Ahmedabad Chapter')
    else if (scope == 'Private')
      const Text('Only invited peers can enter.'),
  ];
}
