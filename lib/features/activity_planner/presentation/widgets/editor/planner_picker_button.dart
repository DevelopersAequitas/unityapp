import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';

class PlannerPickerButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const PlannerPickerButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20, color: p.textSecondary),
      label: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.centerLeft,
      ),
    );
  }
}
