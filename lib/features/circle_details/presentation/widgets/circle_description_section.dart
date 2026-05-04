import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleDescriptionSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleDescriptionSection({
    super.key,
    required this.circle,
  });

  @override
  Widget build(BuildContext context) {
    return CircleInfoSection(
      title: 'Description',
      icon: Icons.description_outlined,
      children: [
        Text(
          circle.description.isNotEmpty
              ? circle.description
              : 'Details about this circle will appear here.',
          style: AppTypography.bodySmall.copyWith(
            color: AppColor.textSecondary,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}
