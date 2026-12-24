part of '../peers_talk.dart';

extension _HomeFilters on _HomeState {
  List<Widget> filters(BuildContext context) => [
    TextField(
      controller: search,
      onChanged: (_) => refreshView(() {}),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        hintText: 'Search discussions',
        border: OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 4,
      children: [
        for (final t in ['Live now', 'Upcoming', 'My discussions'])
          DiscussionChoiceChip(
            label: t,
            selected: tab == t,
            onTap: () => refreshView(() => tab = t),
          ),
      ],
    ),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final t in ['All', ..._topics])
            TextButton(
              onPressed: () => refreshView(() => topic = t),
              child: Text(
                t,
                style: TextStyle(
                  fontWeight: topic == t ? FontWeight.w500 : FontWeight.normal,
                  decoration: topic == t ? TextDecoration.underline : null,
                ),
              ),
            ),
        ],
      ),
    ),
    Text(
      tab == 'Live now' ? 'Recommended for you' : tab,
      style: Theme.of(context).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
  ];

  Widget activityButton(BuildContext context) => IconButton(
    tooltip: 'Activity',
    onPressed: () => discussionSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Preview activity')),
            for (final a in model.activity) ListTile(title: Text(a)),
            if (model.activity.isEmpty)
              const ListTile(
                title: Text('Your reminders and invitations will appear here.'),
              ),
          ],
        ),
      ),
    ),
    icon: const Icon(Icons.notifications_none_rounded),
  );
}
