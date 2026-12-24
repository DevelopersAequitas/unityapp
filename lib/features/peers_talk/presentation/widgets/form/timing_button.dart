import 'package:flutter/material.dart';

class TimingButton extends StatelessWidget {
  const TimingButton({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.trailing,
    required this.onPressed,
  });
  final IconData icon, trailing;
  final String label, value;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      alignment: Alignment.centerLeft,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      minimumSize: const Size.fromHeight(48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    onPressed: onPressed,
    child: Row(
      children: [
        Icon(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        Icon(trailing),
      ],
    ),
  );
}
