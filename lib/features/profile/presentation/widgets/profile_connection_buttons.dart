import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileConnectionButtons extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileConnectionButtons({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              // Handle connect tap
            },
            icon: const Icon(Icons.person_add_outlined, size: 20),
            label: const Text('Connect'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: scaleFor(12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(scaleFor(12)),
              ),
            ),
          ),
        ),
        SizedBox(width: scaleFor(12)),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              // Handle message tap
            },
            icon: const Icon(Icons.mail_outline, size: 20),
            label: const Text('Message'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColor.primary,
              side: BorderSide(color: AppColor.primary),
              padding: EdgeInsets.symmetric(vertical: scaleFor(12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(scaleFor(12)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
