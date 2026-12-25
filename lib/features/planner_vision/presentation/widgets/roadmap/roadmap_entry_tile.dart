import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// One saved answer in a list.
class RoadmapEntryTile extends StatelessWidget {
  const RoadmapEntryTile({
    super.key,
    required this.text,
    this.detail = '',
    this.leading,
    this.trailing,
    this.isPicked = false,
    this.onTap,
    this.onDelete,
  });
  final String text, detail;
  final Widget? leading, trailing;
  final bool isPicked;
  final VoidCallback? onTap, onDelete;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isPicked ? p.accent : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  if (leading case final leading?) ...[
                    leading,
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          style: AppTypography.bodyLarge.copyWith(
                            color: p.textPrimary,
                          ),
                        ),
                        if (detail.isNotEmpty)
                          Text(
                            detail,
                            style: AppTypography.bodySmall.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ?trailing,
                  if (onDelete != null)
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: p.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
