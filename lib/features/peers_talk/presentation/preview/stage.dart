part of '../peers_talk.dart';

class _Stage extends StatefulWidget {
  const _Stage(this.model, this.room);
  final _Preview model;
  final _Room room;
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  _Preview get m => widget.model;
  _Room get r => widget.room;
  bool get joined => m.active == r;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(action);
    m.update();
  }

  void done(String message) {
    m.log(message);
    _notice(context, message);
  }

  void exit({bool mini = false}) {
    if (joined) {
      if (mini) {
        m.mini = true;
        m.update();
      } else {
        m.leave();
      }
    }
    Navigator.pop(context);
  }

  void refreshView(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !joined,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && joined) {
          exit(mini: true);
        }
      },
      child: Scaffold(
        appBar: AppCommonBar(
          title: 'Group Discussion',
          showBack: true,
          actions: [
            if (joined)
              IconButton(
                tooltip: 'Minimize',
                onPressed: () => exit(mini: true),
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
            IconButton(
              tooltip: 'Discussion options',
              onPressed: options,
              icon: const Icon(Icons.more_vert),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${r.scope} · ${participants.length} peers'),
              Text(
                r.name,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(r.topic),
              const SizedBox(height: 12),
              const Text('Preview · Audio off', style: AppTypography.bodySmall),
              if (r.ended)
                const Text('Session ended')
              else if (r.date != null) ...[
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text(_when(context, r.date!)),
                ),
                SwitchListTile(
                  title: const Text('Preview reminder'),
                  value: r.reminder,
                  onChanged: (v) {
                    change(() => r.reminder = v);
                    m.log(
                      '${v ? "Reminder set" : "Reminder removed"} · ${r.name}',
                    );
                  },
                ),
                if (r.mine)
                  TextButton(
                    onPressed: () => change(() => r.date = null),
                    child: const Text('Start now'),
                  ),
              ] else
                ...stageContent(context),
            ],
          ),
        ),
        bottomNavigationBar: stageBar(context),
      ),
    );
  }
}
