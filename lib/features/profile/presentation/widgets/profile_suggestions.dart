import 'package:flutter/material.dart';

class ProfileSuggestions extends StatelessWidget {
  final TextEditingController controller;
  final String title;
  final List<String> options;
  final bool replace;

  const ProfileSuggestions({
    super.key,
    required this.controller,
    required this.title,
    required this.options,
    this.replace = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        icon: const Icon(Icons.lightbulb_outline, size: 17),
        label: const Text('See suggestions'),
        onPressed: () async {
          FocusScope.of(context).unfocus();
          final choice = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            builder: (sheet) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                children: [
                  Text(title, style: Theme.of(sheet).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final option in options)
                        ActionChip(
                          label: Text(option),
                          onPressed: () => Navigator.pop(sheet, option),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('You can also type your own in the field.'),
                ],
              ),
            ),
          );
          if (!context.mounted || choice == null) return;
          final current = controller.text.trim();
          if (!replace &&
              current
                  .split(',')
                  .any(
                    (part) => part.trim().toLowerCase() == choice.toLowerCase(),
                  ))
            return;
          controller.text = replace || current.isEmpty
              ? choice
              : '$current, $choice';
        },
      ),
    );
  }
}
