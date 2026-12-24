import 'package:flutter/material.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// Back and Continue. It sits above the keyboard.
class CreateBottomBar extends StatelessWidget {
  final bool showBack;
  final bool isLast;
  final bool isSending;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const CreateBottomBar({
    super.key,
    required this.showBack,
    required this.isLast,
    required this.isSending,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            if (showBack) ...[
              TextButton(
                onPressed: isSending ? null : onBack,
                style: TextButton.styleFrom(
                  foregroundColor: p.textPrimary,
                  minimumSize: const Size(72, 48),
                ),
                child: const Text('Back'),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: PrimaryPillButton(
                label: isLast ? 'Send invitations' : 'Continue',
                height: 48,
                showArrow: false,
                isLoading: isSending,
                onPressed: onNext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
