import 'package:flutter/material.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// A yes or no question before a step that cannot be undone.
Future<bool> confirmGroupMeetingStep(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Go back'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: PlannerPalette.of(context).danger,
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed == true;
}
