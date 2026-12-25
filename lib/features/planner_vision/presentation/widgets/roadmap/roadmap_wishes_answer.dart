import 'package:flutter/material.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import '../../../../activity_planner/presentation/widgets/planner_sheet_frame.dart';
import '../../../domain/entities/vision_entities.dart';
import 'roadmap_list_answer.dart';

/// Wishes for the next ten years. Each one gets a year.
class RoadmapWishesAnswer extends StatelessWidget {
  const RoadmapWishesAnswer({
    super.key,
    required this.wishes,
    required this.ideas,
    required this.isBusy,
    required this.onAdd,
    required this.onYear,
    required this.onDelete,
  });
  final List<VisionEntryEntity> wishes;
  final List<String> ideas;
  final bool isBusy;
  final Future<bool> Function(String title, String year) onAdd;
  final void Function(VisionEntryEntity wish, String year) onYear;
  final ValueChanged<VisionEntryEntity> onDelete;

  static Future<String?> _askYear(BuildContext context, String current) =>
      showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        shape: PlannerSheetFrame.shape,
        builder: (sheet) => PlannerSheetFrame(
          title: 'In which year from now?',
          icon: Icons.event_outlined,
          children: [
            PlannerChoiceChips<String>(
              options: [for (var i = 1; i <= 10; i++) '$i'],
              isSelected: (year) => year == current,
              label: (year) => 'Year $year',
              onTap: (year) => Navigator.pop(sheet, year),
            ),
          ],
        ),
      );

  Future<bool> _add(BuildContext context, String title) async {
    final year = await _askYear(context, '');
    return year != null && await onAdd(title, year);
  }

  @override
  Widget build(BuildContext context) => RoadmapListAnswer(
    entries: wishes,
    field: 'title',
    ideas: ideas,
    isBusy: isBusy,
    onAdd: (title) => _add(context, title),
    onDelete: onDelete,
    trailing: (wish) => TextButton(
      onPressed: isBusy
          ? null
          : () async {
              final year = await _askYear(context, wish.field('year'));
              if (year != null) onYear(wish, year);
            },
      child: Text('Year ${wish.field('year')}'),
    ),
  );
}
