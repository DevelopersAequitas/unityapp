import 'package:flutter/material.dart';

import '../../../core/theme/app_color.dart';

/// Group Discussion surfaces that need a light and a dark value.
class DiscussionColors {
  DiscussionColors.of(BuildContext context)
    : _scheme = Theme.of(context).colorScheme;

  final ColorScheme _scheme;
  bool get _dark => _scheme.brightness == Brightness.dark;

  Color get ink => _scheme.onSurface;
  Color get border => _dark ? AppColor.darkBorder : AppColor.lightBorder;
  Color get skeleton => _dark
      ? AppColor.darkTextDisabled.withValues(alpha: .5)
      : AppColor.lightBorder;
  Color get panel =>
      _dark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceMuted;
  Color get accentFill =>
      AppColor.primaryBlue.withValues(alpha: _dark ? .28 : .1);
  Color get muted =>
      _dark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
}
