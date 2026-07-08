import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class PhoneInputDialog extends StatefulWidget {
  final ValueChanged<String> onSubmit;

  const PhoneInputDialog({super.key, required this.onSubmit});

  static Future<void> show(BuildContext context, {required ValueChanged<String> onSubmit}) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => PhoneInputDialog(onSubmit: onSubmit),
    );
  }

  @override
  State<PhoneInputDialog> createState() => _PhoneInputDialogState();
}

class _PhoneInputDialogState extends State<PhoneInputDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppColor.background,
      title: Row(
        children: [
          const Icon(Iconsax.mobile, color: AppColor.primary),
          const SizedBox(width: 8),
          Text(
            'Phone Number Required',
            style: AppTypography.title.copyWith(
              color: AppColor.textPrimary,
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'To continue with Zoho checkout, please enter your mobile number.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              keyboardType: TextInputType.phone,
              style: AppTypography.body.copyWith(color: AppColor.textPrimary),
              decoration: InputDecoration(
                labelText: 'Mobile Number',
                labelStyle: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
                hintText: 'e.g. +919999999999',
                hintStyle: AppTypography.bodySmall.copyWith(color: AppColor.textTertiary),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                // prefixIcon: const Icon(Iconsax.android),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your phone number';
                }
                if (value.trim().length < 8) {
                  return 'Please enter a valid phone number';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTypography.buttonOutline.copyWith(color: AppColor.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.primary,
            foregroundColor: AppColor.textOnPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              final phone = _controller.text.trim();
              Navigator.of(context).pop();
              widget.onSubmit(phone);
            }
          },
          child: Text(
            'Continue',
            style: AppTypography.button.copyWith(color: AppColor.textOnPrimary),
          ),
        ),
      ],
    );
  }
}
