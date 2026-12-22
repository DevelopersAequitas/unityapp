import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';

class DiscussionChoiceChip extends StatelessWidget {
  const DiscussionChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(8);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: AppColor.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Ink(
              decoration: BoxDecoration(
                gradient: selected ? AppColor.brandGradient : null,
                color: selected ? null : colors.surface,
                borderRadius: radius,
                border: Border.all(
                  color: selected
                      ? AppColor.transparent
                      : colors.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? AppColor.white : colors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
