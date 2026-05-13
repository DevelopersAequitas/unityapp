import 'package:flutter/material.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleLeadershipSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleLeadershipSection({
    super.key,
    required this.circle,
  });

  @override
  Widget build(BuildContext context) {
    return CircleInfoSection(
      title: 'Leadership',
      icon: Icons.admin_panel_settings_outlined,
      children: [
        CircleLeadershipDetail(
          role: 'Founder',
          name: circle.founderName,
          city: circle.founderCity,
          company: circle.founderCompany,
        ),
        const Divider(height: 32),
        CircleLeadershipDetail(
          role: 'Circle Director',
          name: circle.directorName,
          city: circle.directorCity,
          company: circle.directorCompany,
        ),
        const Divider(height: 32),
        CircleLeadershipDetail(
          role: 'Industry Director',
          name: circle.industryDirectorName,
          city: circle.industryDirectorCity,
          company: circle.industryDirectorCompany,
        ),
        if (circle.dedName.isNotEmpty) ...[
          const Divider(height: 32),
          CircleLeadershipDetail(
            role: 'DED',
            name: circle.dedName,
            city: circle.dedCity,
            company: circle.dedCompany,
          ),
        ],
      ],
    );
  }
}
