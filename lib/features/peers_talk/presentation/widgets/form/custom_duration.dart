import 'package:flutter/material.dart';
import '../../../domain/entities/discussion_draft_entity.dart';
import '../../discussion_action_style.dart';

class CustomDuration extends StatefulWidget {
  const CustomDuration(this.current, {super.key});
  final int? current;
  @override
  State<CustomDuration> createState() => _CustomDurationState();
}

class _CustomDurationState extends State<CustomDuration> {
  late final _controller = TextEditingController(
    text: widget.current?.toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Duration in minutes',
            helperText: 'Enter 5 to 4320 minutes (up to 72 hours)',
          ),
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, text, _) {
            final minutes = int.tryParse(text.text.trim());
            return FilledButton(
              style: discussionActionStyle,
              onPressed: DiscussionDraftEntity.isValidDuration(minutes)
                  ? () => Navigator.pop(context, minutes)
                  : null,
              child: const Text('Set duration'),
            );
          },
        ),
      ],
    ),
  );
}
