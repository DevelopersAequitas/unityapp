import 'package:flutter/material.dart';
import 'discussion_action_style.dart';
import 'discussion_sheet.dart';

Future<bool> confirmDiscussion(BuildContext c, String title) async =>
    await discussionSheet<bool>(
      context: c,
      builder: (d) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Text(title, style: Theme.of(d).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: discussionActionStyle,
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;
