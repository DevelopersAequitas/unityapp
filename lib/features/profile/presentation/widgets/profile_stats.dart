import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

class ProfileStats extends StatelessWidget {
  final int posts;
  final int connections;
  final int badges;
  final double Function(double) scaleFor;
  final bool isLoadingConnections;

  const ProfileStats({
    super.key,
    required this.posts,
    required this.connections,
    required this.badges,
    required this.scaleFor,
    this.isLoadingConnections = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: scaleFor(20)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem('Posts', NumberFormat.compact().format(posts)),
          _buildDivider(),
          _buildStatItem(
            'Connections',
            isLoadingConnections
                ? '...'
                : NumberFormat.compact().format(connections),
          ),
          _buildDivider(),
          _buildStatItem('Badges', NumberFormat.compact().format(badges)),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.h3.copyWith(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: scaleFor(4)),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColor.textSecondary),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: scaleFor(30),
      width: 1,
      color: AppColor.borderLight,
    );
  }
}
