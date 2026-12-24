part of '../peers_talk.dart';

extension _HostSubmit on _HostState {
  Widget hostSubmit(BuildContext context, {required bool reserved}) =>
      FilledButton(
        style: discussionActionStyle,
        onPressed: title.isEmpty || reserved
            ? null
            : () {
                if (date != null && !date!.isAfter(DateTime.now())) {
                  _notice(context, 'Choose a future time.');
                  return;
                }
                if (scope == 'Private' && roles.isEmpty) {
                  _notice(context, 'Invite at least one peer.');
                  return;
                }
                Navigator.pop(
                  context,
                  _Room(
                    title,
                    description.isEmpty ? 'Hosted by you' : description,
                    switch (scope) {
                      'Circle' => 'Manufacturing Circle',
                      'Chapter' => 'Ahmedabad Chapter',
                      _ => scope,
                    },
                    category,
                    date: date,
                    mine: true,
                    handAllowed: hands,
                    chatAllowed: chat,
                    speakers: ids('Speaker'),
                    mods: ids('Moderator'),
                    guests: roles.keys.toSet(),
                  ),
                );
              },
        child: Text(date == null ? 'Create preview' : 'Schedule preview'),
      );
}
