import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CircleInfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const CircleInfoSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.cardBorder, width: 1),
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withValues(alpha: 0.04),
        //     blurRadius: 16,
        //     offset: const Offset(0, 4),
        //   ),
        // ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColor.primary),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class CircleDetailInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const CircleDetailInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 0),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CircleLeadershipDetail extends StatelessWidget {
  final String role;
  final String name;
  final String city;
  final String company;
  final VoidCallback? onTap;

  const CircleLeadershipDetail({
    super.key,
    required this.role,
    required this.name,
    required this.city,
    required this.company,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          role,
          style: AppTypography.labelSmall.copyWith(
            color: AppColor.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 0),
        Text(
          name.isNotEmpty ? name.toUpperCase() : '',
          style: TextStyle(
            color: onTap != null ? AppColor.primary : AppColor.textPrimary,
            decoration: onTap != null ? TextDecoration.underline : null,
            decorationColor: onTap != null ? AppColor.primary : null,
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
        ),
        if (company.isNotEmpty || city.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '${company.isNotEmpty ? company : ''}${company.isNotEmpty && city.isNotEmpty ? ' • ' : ''}${city.isNotEmpty ? city : ''}',
            style: TextStyle(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ],
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: content,
        ),
      );
    }

    return content;
  }
}
