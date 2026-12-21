import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/smart_connect_cubit.dart';

/// Two buttons that switch between the QR scanner and the card scanner.
class SmartConnectModeSelector extends StatelessWidget {
  const SmartConnectModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SmartConnectCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: BlocBuilder<SmartConnectCubit, SmartConnectMode?>(
        builder: (context, selected) => Row(
          spacing: 8,
          children: [
            for (final (mode, label, icon) in const [
              (SmartConnectMode.qr, 'QR Code', Icons.qr_code_2),
              (SmartConnectMode.card, 'Business Card', Icons.badge_outlined),
            ])
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: _ModeButton(
                    label: label,
                    icon: icon,
                    isSelected: selected == mode,
                    onTap: () => cubit.select(mode),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final fg = isSelected ? AppColor.white : p.textPrimary;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? p.accent : AppColor.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: isSelected ? p.accent : p.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: fg),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
