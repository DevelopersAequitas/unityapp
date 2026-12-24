import 'package:flutter/material.dart';
import '../discussion_sheet.dart';

class DiscussionChoice extends StatelessWidget {
  const DiscussionChoice({
    super.key,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.leading,
    this.fieldDecoration,
  });
  final String title;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final Widget? leading;
  final InputDecoration? fieldDecoration;

  @override
  Widget build(BuildContext context) {
    Future<void> open() async {
      final selected = await discussionSheet<String>(
        context: context,
        builder: (c) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(title, style: Theme.of(c).textTheme.titleLarge),
            ),
            for (final option in options.entries)
              ListTile(
                title: Text(option.value),
                selected: option.key == value,
                trailing: option.key == value ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, option.key),
              ),
          ],
        ),
      );
      if (context.mounted && selected != null) onChanged(selected);
    }

    final decoration = fieldDecoration;
    if (decoration != null) {
      return Semantics(
        button: true,
        child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: decoration.copyWith(
              labelText: title,
              suffixIcon: const Icon(Icons.expand_more_rounded),
            ),
            child: Text(
              options[value] ?? 'Select',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: leading,
      title: Text(title),
      subtitle: Text(options[value] ?? 'Select'),
      trailing: const Icon(Icons.chevron_right),
      onTap: open,
    );
  }
}
