import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';

/// The full-width button of a card. White on the navy card, blue elsewhere.
class HomeConnectButton extends StatelessWidget {
  final String label;
  final bool isInverted;
  final bool isBusy;
  final VoidCallback onTap;

  const HomeConnectButton({
    super.key,
    required this.label,
    required this.isInverted,
    required this.isBusy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = isInverted ? AppColor.white : AppColor.primaryBlue;
    final foreground = isInverted ? AppColor.primaryBlue : AppColor.white;
    return Semantics(
      button: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: isBusy ? null : onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              heightFactor: 1,
              child: isBusy
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  : Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
