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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      minimumSize: const Size(136, 48),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: AppTypography.titleMedium,
    ),
    child: const Text(
      'Join Open Mic',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    ),
  );
}
