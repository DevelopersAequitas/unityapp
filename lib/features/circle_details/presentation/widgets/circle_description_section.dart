import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleDescriptionSection extends StatefulWidget {
  final CircleDetailsEntity circle;

  const CircleDescriptionSection({
    super.key,
    required this.circle,
  });

  @override
  State<CircleDescriptionSection> createState() => _CircleDescriptionSectionState();
}

class _CircleDescriptionSectionState extends State<CircleDescriptionSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.circle.description.isNotEmpty
        ? widget.circle.description
        : 'Details about this circle will appear here.';

    final bool canExpand = text.length > 150;

    return CircleInfoSection(
      title: 'About This Circle',
      icon: Icons.description_outlined,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              maxLines: canExpand && !_isExpanded ? 3 : null,
              overflow: canExpand && !_isExpanded ? TextOverflow.ellipsis : null,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
                height: 1.55,
              ),
            ),
            if (canExpand) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                child: Text(
                  _isExpanded ? 'Show Less' : 'Show More',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.buttonbackgroundcolor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
