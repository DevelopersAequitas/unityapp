import 'package:flutter/material.dart';

/// Calls [onOpened] each time the tab at [index] becomes the open one.
class CardsTabEffects extends StatefulWidget {
  final int index;
  final VoidCallback onOpened;
  final Widget child;

  const CardsTabEffects({
    super.key,
    required this.index,
    required this.onOpened,
    required this.child,
  });

  @override
  State<CardsTabEffects> createState() => _CardsTabEffectsState();
}

class _CardsTabEffectsState extends State<CardsTabEffects> {
  TabController? _tabs;
  int _last = -1;

  void _changed() {
    final tabs = _tabs!;
    if (tabs.indexIsChanging) return;
    if (tabs.index == widget.index && _last != widget.index) widget.onOpened();
    _last = tabs.index;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabs?.removeListener(_changed);
    _tabs = DefaultTabController.of(context)..addListener(_changed);
    _last = _tabs!.index;
  }

  @override
  void dispose() {
    _tabs?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
