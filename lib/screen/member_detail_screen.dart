import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/circle_model.dart';

class MemberDetailScreen extends StatelessWidget {
  final CircleMember member;

  const MemberDetailScreen({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);
    final double avatarRadius = scaleFor(50);
    final double nameFontSize = scaleFor(24);
    final double usernameFontSize = scaleFor(16);
    final double bioFontSize = scaleFor(14);
    final double buttonFontSize = scaleFor(16);
    final double buttonVerticalPadding = scaleFor(14);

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
          'Member Profile',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: avatarRadius,
                    backgroundImage: AssetImage(member.avatar),
                  ),
                  SizedBox(height: scaleFor(12)),
                  Text(
                    member.name,
                    style: TextStyle(
                      fontSize: nameFontSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: scaleFor(4)),
                  Text(
                    member.username,
                    style: TextStyle(
                      fontSize: usernameFontSize,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (member.bio != null) ...[
                    SizedBox(height: scaleFor(12)),
                    Text(
                      member.bio!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: bioFontSize,
                        color: Colors.grey.shade700,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: scaleFor(24)),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: buttonVerticalPadding),
                      side: BorderSide(color: AppColor.buttonbackgroundcolor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {},
                    child: Text(
                      'Connect',
                      style: TextStyle(
                        color: AppColor.buttonbackgroundcolor,
                        fontSize: buttonFontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: scaleFor(12)),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      padding: EdgeInsets.symmetric(vertical: buttonVerticalPadding),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {},
                    child: Text(
                      'Message',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: buttonFontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: scaleFor(24)),

            // Statistics
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatCard('128', 'Posts', scaleFor),
                _buildStatCard('512', 'Connections', scaleFor),
                _buildStatCard('12', 'Badges', scaleFor),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, double Function(double) scaleFor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(20), vertical: scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: scaleFor(20),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: scaleFor(4)),
          Text(
            label,
            style: TextStyle(
              fontSize: scaleFor(12),
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

