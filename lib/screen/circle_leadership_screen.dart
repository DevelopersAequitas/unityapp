import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/circle_model.dart';

class CircleLeadershipScreen extends StatelessWidget {
  final CircleModel circle;

  const CircleLeadershipScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);
    final double titleFontSize = scaleFor(18);
    final double nameFontSize = scaleFor(16);
    final double roleFontSize = scaleFor(14);

    // Separate leaders by role
    final leaders = circle.leaders.where((l) => l.role.contains('Founder') || l.role.contains('Lead')).toList();
    final admins = circle.leaders.where((l) => l.role.contains('Admin')).toList();
    final moderators = circle.leaders.where((l) => l.role.contains('Moderator')).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leadership Tab',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Leaders Section
            Text(
              'Leaders (${leaders.length})',
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: scaleFor(12)),
            ...leaders.map((leader) => _buildLeaderCard(leader, scaleFor, nameFontSize, roleFontSize)),
            SizedBox(height: scaleFor(24)),

            // Administrators Section
            Text(
              'Administrators (${admins.length})',
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: scaleFor(12)),
            if (admins.isEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: scaleFor(12)),
                child: Text(
                  'No Administrators Assigned',
                  style: TextStyle(
                    fontSize: roleFontSize,
                    color: Colors.grey.shade600,
                  ),
                ),
              )
            else
              ...admins.map((admin) => _buildLeaderCard(admin, scaleFor, nameFontSize, roleFontSize)),
            SizedBox(height: scaleFor(24)),

            // Moderators Section
            Text(
              'Moderators (${moderators.length})',
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: scaleFor(12)),
            if (moderators.isEmpty)
              Text(
                'No Moderators Assigned',
                style: TextStyle(
                  fontSize: roleFontSize,
                  color: Colors.grey.shade600,
                ),
              )
            else
              ...moderators.map((mod) => _buildLeaderCard(mod, scaleFor, nameFontSize, roleFontSize)),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderCard(
    CircleLeader leader,
    double Function(double) scaleFor,
    double nameFontSize,
    double roleFontSize,
  ) {
    return Card(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.all(scaleFor(12)),
        leading: CircleAvatar(
          radius: scaleFor(25),
          backgroundImage: AssetImage(leader.avatar),
        ),
        title: Text(
          '${leader.name} - ${leader.role}',
          style: TextStyle(
            fontSize: nameFontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Container(
          padding: EdgeInsets.all(scaleFor(6)),
          decoration: BoxDecoration(
            color: AppColor.backgroundLight,
            borderRadius: BorderRadius.circular(scaleFor(6)),
          ),
          child: Icon(
            Icons.arrow_forward_ios,
            size: scaleFor(12),
            color: AppColor.iconSecondary,
          ),
        ),
      ),
    );
  }
}

