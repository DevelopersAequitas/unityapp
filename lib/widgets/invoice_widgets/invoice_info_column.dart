import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class InvoiceInfoColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const InvoiceInfoColumn({super.key, required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary, letterSpacing: 1)),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.title.copyWith(color: valueColor, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
