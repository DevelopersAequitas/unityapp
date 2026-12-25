import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import 'roadmap_ideas.dart';

/// Typed words, which an idea can fill in. Give it a key for each question.
class RoadmapTextAnswer extends StatefulWidget {
  const RoadmapTextAnswer({
    super.key,
    required this.text,
    required this.ideas,
    required this.isMultiple,
    required this.onChanged,
  });
  final String text;
  final List<String> ideas;

  /// Ideas add to the answer instead of replacing it.
  final bool isMultiple;
  final ValueChanged<String> onChanged;

  @override
  State<RoadmapTextAnswer> createState() => _RoadmapTextAnswerState();
}

class _RoadmapTextAnswerState extends State<RoadmapTextAnswer> {
  late final _input = TextEditingController(text: widget.text);

  List<String> get _parts => _input.text
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();

  void _toggle(String idea) {
    final parts = _parts;
    final text = !widget.isMultiple
        ? idea
        : (parts.remove(idea) ? parts : [...parts, idea]).join(', ');
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged(text);
    setState(() {});
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _input,
          minLines: widget.isMultiple ? 3 : 1,
          maxLines: widget.isMultiple ? 6 : 1,
          textCapitalization: TextCapitalization.sentences,
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          decoration: plannerInputDecoration(p, hint: 'Write here'),
          onChanged: (text) {
            widget.onChanged(text);
            setState(() {});
          },
        ),
        RoadmapIdeas(
          widget.ideas,
          onTap: _toggle,
          isPicked: (idea) => _parts.contains(idea),
        ),
      ],
    );
  }
}
