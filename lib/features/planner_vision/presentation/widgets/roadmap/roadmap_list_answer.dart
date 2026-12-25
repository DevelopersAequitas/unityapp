import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../domain/entities/vision_entities.dart';
import 'roadmap_entry_tile.dart';
import 'roadmap_ideas.dart';

/// Several short answers, each saved as soon as it is added.
class RoadmapListAnswer extends StatefulWidget {
  const RoadmapListAnswer({
    super.key,
    required this.entries,
    required this.field,
    required this.ideas,
    required this.isBusy,
    required this.onAdd,
    required this.onDelete,
    this.onOpen,
    this.trailing,
  });
  final List<VisionEntryEntity> entries;
  final String field;
  final List<String> ideas;
  final bool isBusy;

  /// Whether it was saved, so the words are only cleared then.
  final Future<bool> Function(String text) onAdd;
  final ValueChanged<VisionEntryEntity> onDelete;
  final ValueChanged<VisionEntryEntity>? onOpen;
  final Widget Function(VisionEntryEntity entry)? trailing;

  @override
  State<RoadmapListAnswer> createState() => _RoadmapListAnswerState();
}

class _RoadmapListAnswerState extends State<RoadmapListAnswer> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _addTyped() async {
    final text = _input.text.trim();
    if (text.isEmpty || widget.isBusy) return;
    if (await widget.onAdd(text)) _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final added = widget.entries.map((e) => e.field(widget.field)).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in widget.entries)
          RoadmapEntryTile(
            key: ValueKey(entry.id),
            text: entry.field(widget.field),
            trailing: widget.trailing?.call(entry),
            onTap: widget.onOpen == null || widget.isBusy
                ? null
                : () => widget.onOpen!(entry),
            onDelete: widget.isBusy ? null : () => widget.onDelete(entry),
          ),
        TextField(
          controller: _input,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          onSubmitted: (_) => _addTyped(),
          decoration: plannerInputDecoration(p, hint: 'Write your own')
              .copyWith(
                suffixIcon: IconButton(
                  tooltip: 'Add',
                  onPressed: widget.isBusy ? null : _addTyped,
                  icon: Icon(Icons.add_rounded, color: p.accent),
                ),
              ),
        ),
        RoadmapIdeas(
          widget.ideas.where((idea) => !added.contains(idea)).toList(),
          onTap: widget.isBusy ? null : widget.onAdd,
        ),
      ],
    );
  }
}
