import 'package:flutter/material.dart';
import '../../discussion_sheet.dart';
import 'custom_duration.dart';

const _presets = {
  null: 'No time limit',
  30: '30 minutes',
  60: '1 hour',
  120: '2 hours',
  1440: 'Full day (24 hours)',
};

/// Null [minutes] means no time limit.
typedef DurationChoice = ({int? minutes});

String durationLabel(int? minutes) => _presets[minutes] ?? '$minutes minutes';

/// Returns null when the user closes the sheet without choosing.
Future<DurationChoice?> showDurationSheet(
  BuildContext context,
  int? current,
) async {
  final (:isCustom, :choice) =
      await discussionSheet<({bool isCustom, DurationChoice? choice})>(
        context: context,
        builder: (context) => _DurationList(current),
      ) ??
      (isCustom: false, choice: null);
  if (!isCustom || !context.mounted) return choice;
  final minutes = await discussionSheet<int>(
    context: context,
    builder: (_) => CustomDuration(current),
  );
  return minutes == null ? null : (minutes: minutes);
}

class _DurationList extends StatelessWidget {
  const _DurationList(this.current);
  final int? current;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    children: [
      ListTile(
        title: Text('How long?', style: Theme.of(context).textTheme.titleLarge),
      ),
      for (final minutes in {..._presets.keys, current})
        ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text(durationLabel(minutes)),
          selected: minutes == current,
          trailing: minutes == current
              ? const Icon(Icons.check_circle_outline)
              : null,
          onTap: () => Navigator.pop(context, (
            isCustom: false,
            choice: (minutes: minutes),
          )),
        ),
      ListTile(
        leading: const Icon(Icons.timer_outlined),
        title: const Text('Custom duration'),
        onTap: () => Navigator.pop(context, (isCustom: true, choice: null)),
      ),
    ],
  );
}
