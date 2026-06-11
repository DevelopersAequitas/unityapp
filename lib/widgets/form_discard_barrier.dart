import 'package:flutter/material.dart';
import 'package:unity/utils/dialog_utils.dart';

class FormDiscardBarrier extends StatelessWidget {
  final Widget child;
  final bool Function() hasUnsavedChanges;

  const FormDiscardBarrier({
    super.key,
    required this.child,
    required this.hasUnsavedChanges,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (hasUnsavedChanges()) {
          final shouldPop = await DialogUtils.showDiscardWarningDialog(context);
          if (shouldPop && context.mounted) {
            Navigator.pop(context, result);
          }
        } else {
          Navigator.pop(context, result);
        }
      },
      child: child,
    );
  }
}
