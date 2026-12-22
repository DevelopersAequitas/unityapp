import 'package:flutter/material.dart';

import '../../../core/theme/app_color.dart';

final discussionActionStyle = FilledButton.styleFrom(
  minimumSize: const Size(64, 48),
  shape: const StadiumBorder(),
  foregroundColor: AppColor.white,
  backgroundColor: AppColor.transparent,
  backgroundBuilder: (context, states, child) {
    if (states.contains(WidgetState.disabled)) {
      return child ?? const SizedBox.shrink();
    }
    return Ink(
      decoration: const ShapeDecoration(
        shape: StadiumBorder(),
        gradient: AppColor.brandGradient,
      ),
      child: child,
    );
  },
);
