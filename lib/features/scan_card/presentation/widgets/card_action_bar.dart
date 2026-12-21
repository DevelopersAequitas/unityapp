import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/business_card_entity.dart';
import '../utils/card_actions.dart';

/// Quick ways to reach the person on a saved card. Only what the card has is
/// shown, and saving to contacts is always there.
class CardActionBar extends StatelessWidget {
  final BusinessCardEntity card;

  const CardActionBar({super.key, required this.card});

  Future<void> _run(
    BuildContext context,
    Future<bool> action,
    String failure,
  ) async {
    final ok = await action;
    if (!ok && context.mounted) AppSnackBar.showError(context, failure);
  }

  @override
  Widget build(BuildContext context) {
    final d = card.details;
    final items = <(IconData, String, VoidCallback)>[
      if (d.phone.isNotEmpty)
        (
          Icons.phone_outlined,
          'Call',
          () => _run(
            context,
            CardActions.call(d.phone),
            'Could not start the call',
          ),
        ),
      if (d.email.isNotEmpty)
        (
          Icons.mail_outline,
          'Email',
          () => _run(context, CardActions.email(d.email), 'No email app found'),
        ),
      if (d.website.isNotEmpty)
        (
          Icons.language,
          'Website',
          () => _run(
            context,
            CardActions.website(d.website),
            'Could not open the link',
          ),
        ),
      (
        Icons.person_add_alt_outlined,
        'Contacts',
        () async {
          final ok = await CardActions.saveToContacts(d);
          if (ok && context.mounted) {
            AppSnackBar.showSuccess(context, 'Saved to your phone contacts');
          }
        },
      ),
    ];
    return Row(
      children: [
        for (final (icon, label, onTap) in items)
          Expanded(
            child: _ActionButton(icon: icon, label: label, onTap: onTap),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: p.accent),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
