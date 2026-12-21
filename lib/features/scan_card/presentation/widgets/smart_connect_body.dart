import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/smart_connect_cubit.dart';
import 'card_scan_pane.dart';
import 'qr_scan_pane.dart';
import 'smart_connect_mode_selector.dart';

/// The scanner itself: a choice of QR code or business card, and the camera
/// for the one chosen. It sits in the Scan tab, or on its own screen.
///
/// [onSaved] is called when a contact was saved from here. Without it the
/// screen holding the scanner closes instead.
class SmartConnectBody extends StatelessWidget {
  final SmartConnectMode initial;
  final VoidCallback? onSaved;

  const SmartConnectBody({
    super.key,
    this.initial = SmartConnectMode.card,
    this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SmartConnectCubit(initial),
      child: Column(
        children: [
          const SmartConnectModeSelector(),
          Expanded(
            child: BlocBuilder<SmartConnectCubit, SmartConnectMode?>(
              builder: (context, mode) => switch (mode) {
                SmartConnectMode.qr => const QrScanPane(key: ValueKey('qr')),
                SmartConnectMode.card => CardScanPane(
                  key: const ValueKey('card'),
                  onSaved: onSaved,
                ),
                null => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }
}
