import 'package:flutter/material.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleAboutSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleAboutSection({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    final circleType = circle.type.isNotEmpty
        ? (circle.type[0].toUpperCase() + circle.type.substring(1).toLowerCase())
        : 'Community';
    final stageStr = circle.stage.isNotEmpty ? circle.stage : 'Established';
    final industryStr = circle.industryTag.isNotEmpty ? circle.industryTag : 'Global';
    final launchDateStr = circle.launchDate.isNotEmpty ? circle.launchDate : 'N/A';
    final rankingStr = circle.ranking.isNotEmpty
        ? (circle.rankingTitle.isNotEmpty ? '${circle.ranking} (${circle.rankingTitle})' : circle.ranking)
        : 'N/A';

    return CircleInfoSection(
      title: 'Circle Overview',
      icon: Icons.info_outline_rounded,
      children: [
        CircleDetailInfoPair(
          label1: 'Circle Type',
          value1: circleType,
          label2: 'Stage',
          value2: stageStr,
        ),
        CircleDetailInfoPair(
          label1: 'Industry',
          value1: industryStr,
          label2: 'Launch Date',
          value2: launchDateStr,
        ),
        if (circle.ranking.isNotEmpty || circle.cityState.isNotEmpty)
          CircleDetailInfoPair(
            label1: 'Ranking',
            value1: rankingStr,
            label2: 'Location',
            value2: circle.cityState.isNotEmpty ? circle.cityState : 'N/A',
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
