import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileCollabPreferences extends StatelessWidget {
  final bool? willingToMentor;
  final bool? openToCrossCityCollaboration;
  final bool? openToSpeakingAtEvents;
  final double Function(double) scaleFor;

  const ProfileCollabPreferences({
    super.key,
    this.willingToMentor,
    this.openToCrossCityCollaboration,
    this.openToSpeakingAtEvents,
    required this.scaleFor,
  });

  bool get _hasAnyPref =>
      willingToMentor != null ||
      openToCrossCityCollaboration != null ||
      openToSpeakingAtEvents != null;

  @override
  Widget build(BuildContext context) {
    if (!_hasAnyPref) return const SizedBox.shrink();

    final prefs = <_PrefItem>[
      if (willingToMentor != null)
        _PrefItem('Willing to Mentor', willingToMentor!),
      if (openToCrossCityCollaboration != null)
        _PrefItem(
          'Open to Cross-City Collaboration',
          openToCrossCityCollaboration!,
        ),
      if (openToSpeakingAtEvents != null)
        _PrefItem('Open to Speaking at Events', openToSpeakingAtEvents!),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Collaboration Preferences'.toUpperCase(),
          style: AppTypography.caption.copyWith(
            color: AppColor.textTertiary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: scaleFor(10)),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(14)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Column(
            children: [
              for (int i = 0; i < prefs.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColor.borderLight,
                    indent: scaleFor(16),
                    endIndent: scaleFor(16),
                  ),
                _buildPrefRow(prefs[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPrefRow(_PrefItem item) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(13),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.label,
              style: TextStyle(
                color: AppColor.textPrimary,
                fontSize: scaleFor(13),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: scaleFor(10)),
          if (item.isOn) ...[
            Icon(
              Icons.check_circle,
              size: scaleFor(16),
              color: Colors.green.shade600,
            ),
            SizedBox(width: scaleFor(4)),
            Text(
              'Yes',
              style: TextStyle(
                color: Colors.green.shade700,
                fontSize: scaleFor(12),
                fontWeight: FontWeight.w700,
              ),
            ),
          ] else ...[
            Icon(
              Icons.cancel_outlined,
              size: scaleFor(16),
              color: AppColor.textTertiary,
            ),
            SizedBox(width: scaleFor(4)),
            Text(
              'No',
              style: TextStyle(
                color: AppColor.textTertiary,
                fontSize: scaleFor(12),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrefItem {
  final String label;
  final bool isOn;
  const _PrefItem(this.label, this.isOn);
}
