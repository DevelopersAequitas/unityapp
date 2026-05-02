import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/profile_entity.dart';
import 'package:intl/intl.dart';

class ProfileCirclesSection extends StatelessWidget {
  final List<CircleJoinEntity> circles;
  final double Function(double) scaleFor;

  const ProfileCirclesSection({
    super.key,
    required this.circles,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    if (circles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Circles Joined',
          style: TextStyle(
            fontSize: scaleFor(18),
            fontWeight: FontWeight.w800,
            color: AppColor.textHeading,
          ),
        ),
        SizedBox(height: scaleFor(16)),
        ...circles.map((circle) => _buildCircleItem(circle)),
      ],
    );
  }

  Widget _buildCircleItem(CircleJoinEntity circle) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(16)),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: scaleFor(40),
            height: scaleFor(40),
            decoration: BoxDecoration(
              color: AppColor.primary.withOpacity(0.1),
              shape: BoxShape.circle,
              image: _isValidLogoUrl(circle.logoUrl)
                  ? DecorationImage(
                      image: NetworkImage(_formatLogoUrl(circle.logoUrl!)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: !_isValidLogoUrl(circle.logoUrl)
                ? Padding(
                    padding: EdgeInsets.all(scaleFor(6)),
                    child: Image.asset(
                      'assets/circlelogo.png',
                      fit: BoxFit.contain,
                    ),
                  )
                : null,
          ),
          SizedBox(width: scaleFor(16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  circle.name,
                  style: AppTypography.h3.copyWith(
                    color: AppColor.textHeading,
                    fontSize: scaleFor(15),
                  ),
                ),
                SizedBox(height: scaleFor(4)),
                Wrap(
                  spacing: scaleFor(8),
                  runSpacing: scaleFor(4),
                  children: [
                    _buildDateChip('Joined: ${dateFormat.format(circle.joinedAt)}', Colors.green),
                    if (circle.endsAt != null)
                      _buildDateChip('Ends: ${dateFormat.format(circle.endsAt!)}', Colors.orange),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(8), vertical: scaleFor(2)),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(scaleFor(4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color.withOpacity(0.8),
          fontSize: scaleFor(10),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  IconData _getIconData(String? iconName) {
    if (iconName == null) return Icons.group_work_outlined;
    
    switch (iconName.toLowerCase()) {
      case 'flame': return Icons.local_fire_department_outlined;
      case 'nature': return Icons.nature_people_outlined;
      case 'book': return Icons.menu_book_outlined;
      case 'project': return Icons.assignment_outlined;
      case 'business': return Icons.business_center_outlined;
      case 'tech': return Icons.computer_outlined;
      default: return Icons.group_work_outlined;
    }
  }

  bool _isValidLogoUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    // If it starts with http, it's definitely a URL
    if (url.startsWith('http')) return true;
    // If it has a file extension and slashes, it's likely a relative URL path
    if (url.contains('.') && (url.contains('/') || url.contains('\\'))) return true;
    return false;
  }

  String _formatLogoUrl(String url) {
    if (url.startsWith('http')) return url;
    // Ensure relative paths are prefixed with the base domain
    final baseUrl = 'https://peersunity.com';
    if (url.startsWith('/')) {
      return '$baseUrl$url';
    }
    return '$baseUrl/$url';
  }
}
