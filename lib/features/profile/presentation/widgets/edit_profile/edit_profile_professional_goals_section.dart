import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';

import 'skills_interests_overlay.dart';

class EditProfileProfessionalGoalsSection extends StatelessWidget {
  final TextEditingController superpowerController;
  final TextEditingController productsServicesOfferedController;
  final TextEditingController preferredMeetingFormatController;

  final List<String> iCanHelpWith;
  final List<String> iAmLookingFor;
  final List<String> businessKeywords;
  final List<String> industriesOfInterest;
  final List<String> collaborationGoals;

  final bool willingToMentor;
  final bool openToCrossCityCollaboration;
  final bool openToSpeakingAtEvents;

  final Function(String) onAddHelp;
  final Function(int) onRemoveHelp;
  final Function(List<String>)? onSaveHelp;

  final Function(String) onAddLookingFor;
  final Function(int) onRemoveLookingFor;
  final Function(List<String>)? onSaveLookingFor;

  final Function(String) onAddKeyword;
  final Function(int) onRemoveKeyword;
  final Function(List<String>)? onSaveKeyword;

  final Function(String) onAddIndustry;
  final Function(int) onRemoveIndustry;
  final Function(List<String>)? onSaveIndustry;

  final Function(String) onAddGoal;
  final Function(int) onRemoveGoal;
  final Function(List<String>)? onSaveGoal;

  final Function(bool) onWillingToMentorChanged;
  final Function(bool) onOpenToCrossCityChanged;
  final Function(bool) onOpenToSpeakingChanged;

  static const List<String> _commonHelpWith = [
    'Business Strategy',
    'Fundraising & Pitching',
    'Marketing & Branding',
    'Sales & Lead Generation',
    'Technology & Architecture',
    'Hiring & Team Building',
    'Legal & Compliance',
    'Financial Planning',
    'Mentorship & Guidance',
    'Product Development',
    'Operations & Logistics',
    'Global Expansion',
    'UI/UX Design',
    'SEO & Digital Ads',
  ];

  static const List<String> _commonLookingFor = [
    'Investors & Funding',
    'Co-Founders',
    'Strategic Partners',
    'Clients & Customers',
    'Mentors & Advisors',
    'Tech Talent & Developers',
    'Marketing Agencies',
    'Suppliers & Vendors',
    'Cross-City Collaboration',
    'Event Speakers',
    'Beta Testers',
  ];

  static const List<String> _commonKeywords = [
    'B2B',
    'SaaS',
    'E-commerce',
    'Artificial Intelligence',
    'Fintech',
    'Healthtech',
    'Edtech',
    'Sustainability',
    'Real Estate',
    'Consulting',
    'Manufacturing',
    'Retail',
    'D2C',
    'Supply Chain',
  ];

  static const List<String> _commonIndustries = [
    'Information Technology',
    'Financial Services',
    'Healthcare & Biotech',
    'Education & EdTech',
    'Real Estate & Construction',
    'Renewable Energy',
    'Media & Entertainment',
    'Food & Agriculture',
    'Automotive & EV',
    'Logistics & Freight',
    'Fashion & Apparel',
  ];

  static const List<String> _commonGoals = [
    'Joint Ventures',
    'Co-Marketing & Cross Promotion',
    'Product Integration',
    'Knowledge Sharing',
    'Research & Development',
    'Community Building',
    'Channel Partnerships',
    'Speaking Opportunities',
    'Investor Pitching',
  ];

  const EditProfileProfessionalGoalsSection({
    super.key,
    required this.superpowerController,
    required this.productsServicesOfferedController,
    required this.preferredMeetingFormatController,
    required this.iCanHelpWith,
    required this.iAmLookingFor,
    required this.businessKeywords,
    required this.industriesOfInterest,
    required this.collaborationGoals,
    required this.willingToMentor,
    required this.openToCrossCityCollaboration,
    required this.openToSpeakingAtEvents,
    required this.onAddHelp,
    required this.onRemoveHelp,
    this.onSaveHelp,
    required this.onAddLookingFor,
    required this.onRemoveLookingFor,
    this.onSaveLookingFor,
    required this.onAddKeyword,
    required this.onRemoveKeyword,
    this.onSaveKeyword,
    required this.onAddIndustry,
    required this.onRemoveIndustry,
    this.onSaveIndustry,
    required this.onAddGoal,
    required this.onRemoveGoal,
    this.onSaveGoal,
    required this.onWillingToMentorChanged,
    required this.onOpenToCrossCityChanged,
    required this.onOpenToSpeakingChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Professional Goals & Expertise', Iconsax.medal_star),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: superpowerController,
          label: 'Superpower',
          hint: 'What is your unique skill?',
          prefixIcon: const Icon(Iconsax.flash, size: 20),
        ),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: productsServicesOfferedController,
          label: 'Products/Services Offered',
          hint: 'Describe what you provide...',
          maxLines: 3,
          prefixIcon: const Icon(Iconsax.box, size: 20),
        ),
        const SizedBox(height: 24.0),

        _buildListSection(
          context,
          'I Can Help With',
          iCanHelpWith,
          _commonHelpWith,
          onAddHelp,
          onRemoveHelp,
          onSaveHelp,
          Iconsax.user_tick,
        ),
        const SizedBox(height: 16.0),
        _buildListSection(
          context,
          'I Am Looking For',
          iAmLookingFor,
          _commonLookingFor,
          onAddLookingFor,
          onRemoveLookingFor,
          onSaveLookingFor,
          Iconsax.search_status,
        ),
        const SizedBox(height: 16.0),
        _buildListSection(
          context,
          'Business Keywords',
          businessKeywords,
          _commonKeywords,
          onAddKeyword,
          onRemoveKeyword,
          onSaveKeyword,
          Iconsax.tag,
        ),
        const SizedBox(height: 16.0),
        _buildListSection(
          context,
          'Industries of Interest',
          industriesOfInterest,
          _commonIndustries,
          onAddIndustry,
          onRemoveIndustry,
          onSaveIndustry,
          Iconsax.hierarchy,
        ),
        const SizedBox(height: 16.0),
        _buildListSection(
          context,
          'Collaboration Goals',
          collaborationGoals,
          _commonGoals,
          onAddGoal,
          onRemoveGoal,
          onSaveGoal,
          Iconsax.judge,
        ),

        const SizedBox(height: 24.0),
        _buildSectionHeader('Preferences', Iconsax.setting_4),
        const SizedBox(height: 12.0),
        CustomTextField(
          controller: preferredMeetingFormatController,
          label: 'Preferred Meeting Format',
          hint: 'e.g. In-person, Video Call',
          prefixIcon: const Icon(Iconsax.video_vertical, size: 20),
        ),
        const SizedBox(height: 16.0),

        _buildSwitchTile('Willing to Mentor', willingToMentor, onWillingToMentorChanged, Iconsax.teacher),
        _buildSwitchTile('Open to Cross-City Collaboration', openToCrossCityCollaboration, onOpenToCrossCityChanged, Iconsax.map),
        _buildSwitchTile('Open to Speaking at Events', openToSpeakingAtEvents, onOpenToSpeakingChanged, Iconsax.microphone),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Icon(icon, color: AppColor.buttonbackgroundcolor, size: 24.0),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleSmall.bold.withColor(AppColor.headingtext),
          ),
        ),
      ],
    );
  }

  Widget _buildListSection(
    BuildContext context,
    String title,
    List<String> items,
    List<String> suggestions,
    Function(String) onAdd,
    Function(int) onRemove,
    Function(List<String>)? onSave,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, color: AppColor.buttonbackgroundcolor, size: 20.0),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(title, style: AppTypography.titleSmall.medium),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _showBottomSheetOverlay(
                context,
                title: title,
                suggestions: suggestions,
                existingItems: items,
                onAdd: onAdd,
                onRemove: onRemove,
                onSave: onSave,
              ),
              icon: Icon(Iconsax.add_circle, color: AppColor.buttonbackgroundcolor, size: 24.0),
            ),
          ],
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4.0),
            child: Text('None added yet', style: AppTypography.body.withColor(Colors.grey)),
          )
        else
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: items.asMap().entries.map((entry) {
              return Chip(
                label: Text(entry.value, style: AppTypography.body.withSize(11.0)),
                onDeleted: () => onRemove(entry.key),
                deleteIcon: const Icon(Icons.close, size: 18.0),
                backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
              );
            }).toList(),
          ),
      ],
    );
  }

  void _showBottomSheetOverlay(
    BuildContext context, {
    required String title,
    required List<String> suggestions,
    required List<String> existingItems,
    required Function(String) onAdd,
    required Function(int) onRemove,
    Function(List<String>)? onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SkillsInterestsOverlay(
        title: 'Manage $title',
        suggestions: suggestions,
        existingItems: existingItems,
        onAdd: onAdd,
        onRemove: onRemove,
        onSave: onSave,
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, Function(bool) onChanged, IconData icon) {
    return SwitchListTile(
      title: Row(
        children: [
          Icon(icon, size: 22.0, color: Colors.grey),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(title, style: AppTypography.body),
          ),
        ],
      ),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColor.buttonbackgroundcolor,
      contentPadding: EdgeInsets.zero,
    );
  }
}

