import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';

import 'package:intl/intl.dart';

class EditProfileExperienceSection extends StatelessWidget {
  final TextEditingController yearsController;
  final TextEditingController summaryController;
  final DateTime? selectedDate;
  final VoidCallback onSelectDate;
  final VoidCallback? onClearDate;
  final DateTime? selectedAnniversaryDate;
  final VoidCallback? onSelectAnniversaryDate;
  final VoidCallback? onClearAnniversaryDate;

  const EditProfileExperienceSection({
    super.key,
    required this.yearsController,
    required this.summaryController,
    this.selectedDate,
    required this.onSelectDate,
    this.onClearDate,
    this.selectedAnniversaryDate,
    this.onSelectAnniversaryDate,
    this.onClearAnniversaryDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Iconsax.briefcase,
              color: AppColor.buttonbackgroundcolor,
              size: 22.0,
            ),
            SizedBox(width: 8.0),
            Text(
              'Professional Experience',
              style: AppTypography.titleSmall.medium.withColor(
                AppColor.headingtext,
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomTextField(
                controller: yearsController,
                label: 'Years of Exp.',
                hint: 'e.g. 5',
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Iconsax.timer, size: 20),
              ),
            ),
            SizedBox(width: 16.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Date of Birth',
                    style: AppTypography.inputLabel.withColor(
                      Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: onSelectDate,
                    child: Container(
                      height: 52, // Match CustomTextField height roughly
                      padding: EdgeInsets.symmetric(horizontal: 6.0),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Iconsax.calendar_1,
                            color: Colors.grey.shade600,
                            size: 18,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              selectedDate != null
                                  ? DateFormat(
                                      'dd MMM yyyy',
                                    ).format(selectedDate!)
                                  : 'Select Date',
                              style: AppTypography.body.withColor(
                                selectedDate != null
                                    ? Colors.black87
                                    : Colors.grey.shade400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (selectedDate != null && onClearDate != null)
                            GestureDetector(
                              onTap: onClearDate,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4.0),
                                child: Icon(
                                  Icons.close,
                                  color: Colors.grey.shade600,
                                  size: 16,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0),
        // Anniversary Date row
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anniversary Date',
              style: AppTypography.inputLabel.withColor(
                Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: onSelectAnniversaryDate,
              child: Container(
                height: 52,
                padding: EdgeInsets.symmetric(horizontal: 6.0),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey.shade300,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                ),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.calendar_1,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        selectedAnniversaryDate != null
                            ? DateFormat('dd MMM yyyy')
                                .format(selectedAnniversaryDate!)
                            : 'Select Anniversary',
                        style: AppTypography.body.withColor(
                          selectedAnniversaryDate != null
                              ? Colors.black87
                              : Colors.grey.shade400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (selectedAnniversaryDate != null &&
                        onClearAnniversaryDate != null)
                      GestureDetector(
                        onTap: onClearAnniversaryDate,
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Icon(
                            Icons.close,
                            color: Colors.grey.shade600,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: summaryController,
          label: 'Experience Summary',
          hint: 'Briefly describe your experience...',
          maxLines: 3,
          keyboardType: TextInputType.multiline,
        ),
      ],
    );
  }
}
