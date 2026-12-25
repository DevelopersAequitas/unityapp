part of '../live_rooms.dart';

class _LiveStage extends StatefulWidget {
  const _LiveStage(this.talk, this.handsBloc);
  final TalkSession talk;
  final RaisedHandsBloc handsBloc;
  @override
  State<_LiveStage> createState() => _LiveStageState();
}

class _LiveStageState extends State<_LiveStage> {
  TalkSession get t => widget.talk;
  late final String session;

  /// The discussion of the stage opened last.
  static String? openSession;
  bool busy = false, _chatShown = false;
  @override
  void initState() {
    super.initState();
    session = t.session;
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy || session != t.session) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_message(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void refreshView(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RaisedHandsBloc, RaisedHandsState>(
        bloc: widget.handsBloc,
        builder: (context, handsState) => ListenableBuilder(
          listenable: t,
          builder: (context, _) {
            if (t.session != session) {
              return Scaffold(
                appBar: const AppCommonBar(
                  title: 'Group Discussion',
                  showBack: true,
                ),
                body: Center(
                  child: Text(t.error.isEmpty ? 'You left the GD.' : t.error),
                ),
              );
            }
            final invite = t.invitation;
            return PopScope(
              onPopInvokedWithResult: (popped, _) {
                if (popped && session == t.session) t.minimize(true);
              },
              child: Scaffold(
                appBar: AppCommonBar(
                  title: 'Group Discussion',
                  showBack: true,
                  actions: stageActions(context),
                ),
                body: SafeArea(
                  bottom: false,
                  child: RefreshIndicator(
                    onRefresh: t.sync,
                    child: LayoutBuilder(
                      builder: (context, bounds) => ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          ...stageNotices(context, invite),
                          ...stagePeople(
                            context,
                            handsState,
                            bounds.maxWidth - 32,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                bottomNavigationBar: stageControls(context, handsState),
              ),
            );
          },
        ),
      );
}
