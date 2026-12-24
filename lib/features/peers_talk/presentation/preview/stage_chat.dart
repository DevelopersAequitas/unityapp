part of '../peers_talk.dart';

extension _StageChat on _StageState {
  void chat() => discussionSheet<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, refresh) {
        void send() {
          final text = input.text.trim();
          if (text.isEmpty) return;
          refresh(() {
            r.messages.add((_me, text));
            input.clear();
          });
          change(() {});
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(c).height * .58,
              ),
              child: Column(
                children: [
                  const Text('Discussion chat · Preview'),
                  Expanded(
                    child: ListView(
                      reverse: true,
                      children: [
                        for (final msg in r.messages.reversed)
                          ListTile(
                            title: Text(_people[msg.$1].$1),
                            subtitle: Text(msg.$2),
                          ),
                        if (r.messages.isEmpty)
                          const ListTile(title: Text('Start the conversation')),
                      ],
                    ),
                  ),
                  TextField(
                    controller: input,
                    maxLength: 300,
                    onSubmitted: (_) => send(),
                    decoration: InputDecoration(
                      hintText: 'Write a message',
                      suffixIcon: IconButton(
                        onPressed: send,
                        icon: const Icon(Icons.send_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
