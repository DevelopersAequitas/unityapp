import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';

import 'skills_interests_overlay.dart';

class EditProfileSkillsInterestsSection extends StatelessWidget {
  final List<String> skills;
  final List<String> interests;
  final Function(String) onAddSkill;
  final Function(int) onRemoveSkill;
  final Function(String) onAddInterest;
  final Function(int) onRemoveInterest;

  static const List<String> _commonSkills = [
    'Leadership', 'Marketing', 'Sales', 'Strategic Planning',
    'Finance', 'Communication', 'Networking', 'Project Management',
    'Digital Transformation', 'AI & Data Science', 'Product Management',
    'Software Engineering', 'UI/UX Design', 'Business Development',
    'Public Speaking', 'Team Building', 'Problem Solving', 'Creativity'
  ];

  static const List<String> _commonInterests = [
    'Technology', 'Entrepreneurship', 'Travel', 'Reading',
    'Fitness', 'Investing', 'Philanthropy', 'Networking Events',
    'Public Speaking', 'Startup Ecosystem', 'Photography', 'Music',
    'Art', 'Cooking', 'Sustainability', 'Education', 'Health & Wellness'
  ];

  const EditProfileSkillsInterestsSection({
    super.key,
    required this.skills,
    required this.interests,
    required this.onAddSkill,
    required this.onRemoveSkill,
    required this.onAddInterest,
    required this.onRemoveInterest,
  });

  void _showOverlay(BuildContext context, {required bool isSkills}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SkillsInterestsOverlay(
        title: isSkills ? 'Manage Skills' : 'Manage Interests',
        suggestions: isSkills ? _commonSkills : _commonInterests,
        existingItems: isSkills ? skills : interests,
        onAdd: isSkills ? onAddSkill : onAddInterest,
        onRemove: isSkills ? onRemoveSkill : onRemoveInterest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          context,
          title: 'Skills',
          icon: Iconsax.code,
          onAdd: () => _showOverlay(context, isSkills: true),
        ),
        SizedBox(height: 12.0),
        _buildChips(skills, onRemoveSkill, AppColor.buttonbackgroundcolor),
        
        SizedBox(height: 24.0),
        
        _buildSectionHeader(
          context,
          title: 'Interests',
          icon: Iconsax.heart,
          onAdd: () => _showOverlay(context, isSkills: false),
        ),
        SizedBox(height: 12.0),
        _buildChips(interests, onRemoveInterest, Colors.blueGrey),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onAdd,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppColor.buttonbackgroundcolor, size: 22.0),
        SizedBox(width: 8.0),
        Text(
          title,
          style: AppTypography.titleSmall.medium.withColor(AppColor.headingtext),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: onAdd,
          icon: Icon(Icons.add, size: 18.0),
          label: const Text('Add'),
          style: TextButton.styleFrom(
            foregroundColor: AppColor.buttonbackgroundcolor,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  Widget _buildChips(List<String> items, Function(int) onRemove, Color color) {
    if (items.isEmpty) {
      return Text(
        'No items added yet',
        style: AppTypography.caption.withColor(Colors.grey),
      );
    }
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: items.asMap().entries.map((entry) {
        return Chip(
          label: Text(entry.value),
          onDeleted: () => onRemove(entry.key),
          deleteIcon: Icon(Icons.close, size: 15.0),
          backgroundColor: color.withValues(alpha: 0.1),
          labelStyle: AppTypography.captionSmall.medium.withColor(color),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
            side: BorderSide(color: color.withValues(alpha: 0.2)),
          ),
        );
      }).toList(),
    );
  }
}

