import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/planner_calendar_bloc.dart';
import '../bloc/planner_calendar_event.dart';

/// Tells the calendar when its tab is opened, so the phone calendar can be
/// offered then, and not earlier while the member is on a tab beside it.
class PlannerCalendarOpenListener extends StatefulWidget {
  /// The index of the Calendar tab.
  final int tabIndex;
  final Widget child;

  const PlannerCalendarOpenListener({
    super.key,
    required this.tabIndex,
    required this.child,
  });

  @override
  State<PlannerCalendarOpenListener> createState() =>
      _PlannerCalendarOpenListenerState();
}

class _PlannerCalendarOpenListenerState
    extends State<PlannerCalendarOpenListener> {
  TabController? _controller;
  bool _sent = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DefaultTabController.of(context);
    if (controller == _controller) return;
    _controller?.removeListener(_check);
    _controller = controller..addListener(_check);
    _check();
  }

  /// Waits until the member has settled on the tab, not while it slides past.
  void _check() {
    final c = _controller;
    if (_sent || c == null || c.indexIsChanging || c.index != widget.tabIndex) {
      return;
    }
    _sent = true;
    context.read<PlannerCalendarBloc>().add(const PlannerCalendarFirstOpened());
  }

  @override
  void dispose() {
    _controller?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
