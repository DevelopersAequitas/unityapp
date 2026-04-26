import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class InvoiceDetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const InvoiceDetailSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.bold, color: AppColor.textHeading),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}
