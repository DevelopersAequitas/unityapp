import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

class JoinOpenMicButton extends StatelessWidget {
  const JoinOpenMicButton(this.onJoin, {super.key});
  final VoidCallback? onJoin;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onJoin,
    style: FilledButton.styleFrom(
      backgroundColor: AppColor.white,
      foregroundColor: AppColor.primaryBlue,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      minimumSize: const Size(120, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500),
    ),
    child: const Text(
      'Join Open Mic',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    ),
  );
}
