import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import '../../../../activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../domain/entities/roadmap_entities.dart';

/// After the last question: when to look again, and goals from the top four.
class RoadmapEnd extends StatefulWidget {
  const RoadmapEnd({
    super.key,
    required this.roadmap,
    required this.isBusy,
    required this.onFinish,
  });
  final RoadmapEntity roadmap;
  final bool isBusy;
  final void Function(RoadmapReview review, bool addGoals) onFinish;

  @override
  State<RoadmapEnd> createState() => _RoadmapEndState();
}

class _RoadmapEndState extends State<RoadmapEnd> {
  late RoadmapReview _review = widget.roadmap.review;
  bool _addGoals = true;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final rules = widget.roadmap.rules;
    final count = widget.roadmap.priorities
        .where((goal) => goal.goalId == null)
        .length;
    final muted = AppTypography.bodyLarge.copyWith(color: p.textSecondary);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 32),
        Icon(Icons.flag_outlined, size: 48, color: p.accent),
        const SizedBox(height: 16),
        Text(
          'Your roadmap is ready',
          textAlign: TextAlign.center,
          style: AppTypography.titleLarge.copyWith(color: p.textPrimary),
        ),
        if (rules.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(rules.last, textAlign: TextAlign.center, style: muted),
        ],
        const SizedBox(height: 32),
        Text('Show me a reminder to review it', style: muted),
        const SizedBox(height: 8),
        PlannerChoiceChips<RoadmapReview>(
          options: RoadmapReview.values,
          isSelected: (review) => review == _review,
          label: (review) => review.label,
          onTap: (review) => setState(() => _review = review),
        ),
        if (count > 0) ...[
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _addGoals,
            onChanged: (value) => setState(() => _addGoals = value),
            title: Text(
              count == 1 ? 'Create my goal' : 'Create my $count goals',
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
            subtitle: const Text('For the next 12 months, in the Goals tab'),
          ),
        ],
        const SizedBox(height: 32),
        PlannerPrimaryButton(
          label: 'Go to my goals',
          isLoading: widget.isBusy,
          onPressed: () => widget.onFinish(_review, _addGoals && count > 0),
        ),
      ],
    );
  }
}
