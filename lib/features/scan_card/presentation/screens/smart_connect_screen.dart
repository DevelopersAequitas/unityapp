import 'package:flutter/material.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/smart_connect_cubit.dart';
import '../widgets/smart_connect_body.dart';
import '../widgets/smart_connect_header.dart';

/// Connect with People on a screen of its own: one scanner for a Peers QR code
/// or a business card. Pops with true when a contact was saved from here.
class SmartConnectScreen extends StatelessWidget {
  final SmartConnectMode initial;

  const SmartConnectScreen({super.key, this.initial = SmartConnectMode.card});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            const SmartConnectHeader(),
            Expanded(child: SmartConnectBody(initial: initial)),
          ],
        ),
      ),
    );
  }
}
