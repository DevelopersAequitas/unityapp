import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';
import 'planner_add_field.dart';
import 'planner_details_scope.dart';
import 'planner_field_label.dart';
import 'planner_text_inputs.dart';

/// A reference link and free tags such as "Sales".
class PlannerLinksTagsSection extends StatelessWidget {
  const PlannerLinksTagsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return PlannerDetailsScope(
      changed: (a, b) => a.tags != b.tags || a.linkUrl != b.linkUrl,
      builder: (context, d, update) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PlannerFieldLabel('Link'),
          TextFormField(
            initialValue: d.linkUrl ?? '',
            keyboardType: TextInputType.url,
            style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
            decoration: plannerInputDecoration(p, hint: 'Proposal URL'),
            onChanged: (v) => update(d.copyWith(linkUrl: () => v)),
          ),
          const PlannerFieldLabel('Tags'),
          if (d.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in d.tags)
                    InputChip(
                      label: Text(
                        t,
                        style: AppTypography.bodySmall.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                      backgroundColor: p.surface,
                      side: BorderSide(color: p.border),
                      shape: const StadiumBorder(),
                      onDeleted: () => update(
                        d.copyWith(tags: d.tags.where((x) => x != t).toList()),
                      ),
                    ),
                ],
              ),
            ),
          PlannerAddField(
            hint: 'Add a tag and press done',
            resetKey: 'tag-${d.tags.length}',
            onSubmit: (v) {
              if (!d.tags.contains(v)) update(d.copyWith(tags: [...d.tags, v]));
            },
          ),
        ],
      ),
    );
  }
}
