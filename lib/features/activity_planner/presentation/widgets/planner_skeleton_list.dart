import 'package:flutter/material.dart';
import '../utils/planner_palette.dart';

class PlannerSkeletonList extends StatelessWidget {
  const PlannerSkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        height: 72,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _bar(p, 24, 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(p, 160, 12),
                  const SizedBox(height: 8),
                  _bar(p, 96, 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(PlannerPalette p, double w, double h) => Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: p.subtle,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
