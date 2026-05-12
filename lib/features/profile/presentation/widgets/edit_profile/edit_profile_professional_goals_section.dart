import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';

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
  final Function(String) onAddLookingFor;
  final Function(int) onRemoveLookingFor;
  final Function(String) onAddKeyword;
  final Function(int) onRemoveKeyword;
  final Function(String) onAddIndustry;
  final Function(int) onRemoveIndustry;
  final Function(String) onAddGoal;
  final Function(int) onRemoveGoal;
  
  final Function(bool) onWillingToMentorChanged;
  final Function(bool) onOpenToCrossCityChanged;
  final Function(bool) onOpenToSpeakingChanged;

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
    required this.onAddLookingFor,
    required this.onRemoveLookingFor,
    required this.onAddKeyword,
    required this.onRemoveKeyword,
    required this.onAddIndustry,
    required this.onRemoveIndustry,
    required this.onAddGoal,
    required this.onRemoveGoal,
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
        SizedBox(height: 2.h),
        CustomTextField(
          controller: superpowerController,
          label: 'Superpower',
          hint: 'What is your unique skill?',
          prefixIcon: const Icon(Iconsax.flash, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: productsServicesOfferedController,
          label: 'Products/Services Offered',
          hint: 'Describe what you provide...',
          maxLines: 3,
          prefixIcon: const Icon(Iconsax.box, size: 20),
        ),
        SizedBox(height: 3.h),
        
        _buildListSection(context, 'I Can Help With', iCanHelpWith, onAddHelp, onRemoveHelp, Iconsax.user_tick),
        SizedBox(height: 2.h),
        _buildListSection(context, 'I Am Looking For', iAmLookingFor, onAddLookingFor, onRemoveLookingFor, Iconsax.search_status),
        SizedBox(height: 2.h),
        _buildListSection(context, 'Business Keywords', businessKeywords, onAddKeyword, onRemoveKeyword, Iconsax.tag),
        SizedBox(height: 2.h),
        _buildListSection(context, 'Industries of Interest', industriesOfInterest, onAddIndustry, onRemoveIndustry, Iconsax.hierarchy),
        SizedBox(height: 2.h),
        _buildListSection(context, 'Collaboration Goals', collaborationGoals, onAddGoal, onRemoveGoal, Iconsax.judge),
        
        SizedBox(height: 3.h),
        _buildSectionHeader('Preferences', Iconsax.setting_4),
        SizedBox(height: 1.5.h),
        CustomTextField(
          controller: preferredMeetingFormatController,
          label: 'Preferred Meeting Format',
          hint: 'e.g. In-person, Video Call',
          prefixIcon: const Icon(Iconsax.video_vertical, size: 20),
        ),
        SizedBox(height: 2.h),
        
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
          padding: EdgeInsets.all(1.h),
          decoration: BoxDecoration(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(1.h),
          ),
          child: Icon(icon, color: AppColor.buttonbackgroundcolor, size: 20.sp),
        ),
        SizedBox(width: 3.w),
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
    Function(String) onAdd,
    Function(int) onRemove,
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
                  Icon(icon, color: AppColor.buttonbackgroundcolor, size: 16.sp),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Text(title, style: AppTypography.titleSmall.medium),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _showAddDialog(context, title, onAdd),
              icon: Icon(Iconsax.add_circle, color: AppColor.buttonbackgroundcolor, size: 20.sp),
            ),
          ],
        ),
        if (items.isEmpty)
          Padding(
            padding: EdgeInsets.only(left: 1.w),
            child: Text('None added yet', style: AppTypography.body.withColor(Colors.grey)),
          )
        else
          Wrap(
            spacing: 2.w,
            runSpacing: 1.h,
            children: items.asMap().entries.map((entry) {
              return Chip(
                label: Text(entry.value, style: AppTypography.body.withSize(9.sp)),
                onDeleted: () => onRemove(entry.key),
                deleteIcon: Icon(Icons.close, size: 14.sp),
                backgroundColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2.h)),
              );
            }).toList(),
          ),
      ],
    );
  }

  void _showAddDialog(BuildContext context, String title, Function(String) onAdd) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add $title'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: 'Enter item name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                onAdd(controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, Function(bool) onChanged, IconData icon) {
    return SwitchListTile(
      title: Row(
        children: [
          Icon(icon, size: 18.sp, color: Colors.grey),
          SizedBox(width: 3.w),
          Expanded(
            child: Text(title, style: AppTypography.body),
          ),
        ],
      ),
      value: value,
      onChanged: onChanged,
      activeColor: AppColor.buttonbackgroundcolor,
      contentPadding: EdgeInsets.zero,
    );
  }
}
