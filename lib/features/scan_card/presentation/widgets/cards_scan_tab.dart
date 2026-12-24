import 'package:flutter/material.dart';
import '../bloc/smart_connect_cubit.dart';
import 'smart_connect_body.dart';

/// The Scan tab. The camera runs only while this tab is the open one, so it
/// is released the moment the member moves to another tab.
class CardsScanTab extends StatelessWidget {
  final SmartConnectMode mode;
  final VoidCallback onSaved;

  const CardsScanTab({super.key, required this.mode, required this.onSaved});

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (context, _) => tabs.index == 0
          ? SafeArea(
              top: false,
              child: SmartConnectBody(initial: mode, onSaved: onSaved),
            )
          : const SizedBox.shrink(),
    );
  }
}
