import 'package:flutter/material.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleAboutSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleAboutSection({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    return CircleInfoSection(
      title: 'Circle Overview',
      icon: Icons.info_outline_rounded,
      children: [
        CircleDetailInfoRow(
          label: 'Circle Type',
          value: circle.type.isNotEmpty
              ? (circle.type[0].toUpperCase() +
                  circle.type.substring(1).toLowerCase())
              : 'Community',
        ),
        CircleDetailInfoRow(
          label: 'Industry',
          value: circle.industryTag.isNotEmpty ? circle.industryTag : 'Global',
        ),
        CircleDetailInfoRow(
          label: 'Stage',
          value: circle.stage.isNotEmpty ? circle.stage : 'Established',
        ),
        CircleDetailInfoRow(
          label: 'Ranking',
          value: circle.ranking.isNotEmpty 
            ? (circle.rankingTitle.isNotEmpty ? '${circle.ranking} (${circle.rankingTitle})' : circle.ranking)
            : 'N/A',
        ),
        CircleDetailInfoRow(
          label: 'Launch Date',
          value: circle.launchDate.isNotEmpty ? circle.launchDate : 'N/A',
        ),
        if (circle.categories.isNotEmpty)
          CircleDetailInfoRow(
            label: 'Category',
            value: circle.categories.map((c) => c.name).join(', '),
          ),
      ],
    );
  }
}
