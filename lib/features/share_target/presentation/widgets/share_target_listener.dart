import 'package:flutter/material.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/share_target_service.dart';
import '../share_target_actions.dart';

/// Sits on Home, so it only works for signed-in Peers. Something shared before
/// signing in waits until Home opens.
class ShareTargetListener extends StatefulWidget {
  const ShareTargetListener({super.key, required this.child});
  final Widget child;

  @override
  State<ShareTargetListener> createState() => _ShareTargetListenerState();
}

class _ShareTargetListenerState extends State<ShareTargetListener> {
  final _service = ShareTargetService();

  @override
  void initState() {
    super.initState();
    _service.listen(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    try {
      final item = await _service.take();
      if (item != null && mounted) await ShareTargetActions.open(context, item);
    } on ShareTargetException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    } catch (e) {
      debugPrint('[ShareTarget] $e');
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
