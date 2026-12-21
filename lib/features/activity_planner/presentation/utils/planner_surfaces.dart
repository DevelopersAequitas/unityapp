import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

/// Screen background shared with the rest of the app: a very light vertical
/// gradient in light mode and a deep one in dark mode.
class PlannerBackdrop extends StatelessWidget {
  final Widget child;

  const PlannerBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dark ? AppColor.darkBgGradient : AppColor.lightBgGradient,
      ),
      child: child,
    );
  }
}
