import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_bloc.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_event.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class IntroducePeerDialog extends StatefulWidget {
  const IntroducePeerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<IntroducedPeersBloc>(),
        child: const IntroducePeerDialog(),
      ),
    );
  }

  @override
  State<IntroducePeerDialog> createState() => _IntroducePeerDialogState();
}

class _IntroducePeerDialogState extends State<IntroducePeerDialog> {
  final TextEditingController _peerIdController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _peerIdController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final peerId = _peerIdController.text.trim();
      context.read<IntroducedPeersBloc>().add(
            SubmitIntroducePeerEvent(peerId: peerId),
          );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20.0, 20.0, 20.0, bottomInset + 20.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              'Introduce a Peer',
              style: AppTypography.headingMedium.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              'Enter the Peer ID or slug of the member you introduced into the network.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: 16.0),
            TextFormField(
              controller: _peerIdController,
              decoration: InputDecoration(
                labelText: 'Peer ID / Member UUID',
                hintText: 'e.g. 5af7362a-dc85-48ef-be8f-ff18d6a78248',
                filled: true,
                fillColor: AppColor.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter a valid Peer ID';
                }
                return null;
              },
            ),
            const SizedBox(height: 12.0),
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 20.0, color: Colors.amber.shade900),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      'Introduction requests are sent to Admin for approval before being listed.',
                      style: AppTypography.caption.copyWith(
                        color: Colors.amber.shade900,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20.0),
            SizedBox(
              width: double.infinity,
              child: PrimaryPillButton(
                label: 'Submit Introduction Request',
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
