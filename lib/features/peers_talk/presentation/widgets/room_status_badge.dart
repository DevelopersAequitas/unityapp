import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';

class RoomStatusBadge extends StatelessWidget {
  const RoomStatusBadge(
    this.label, {
    super.key,
    required this.live,
    this.onGradient = false,
  });

  final String label;
  final bool live;
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = live
        ? AppColor.lightTextPrimary
        : onGradient
        ? AppColor.white
        : theme.colorScheme.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: live
            ? AppColor.success
            : onGradient
            ? AppColor.black.withValues(alpha: .34)
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!onGradient || live) ...[
                Icon(
                  live ? Icons.circle : Icons.schedule_outlined,
                  size: live ? 8 : 16,
                  color: ink,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label.replaceAll(RegExp(r'\s+'), ' ').trim(),
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelMedium?.copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
