import 'package:flutter/material.dart';
import '../../../../../../core/theme/app_color.dart';
import '../../../../../../core/theme/app_typography.dart';

/// Text styles for the dynamic parts of the celebration creative (a fixed
/// 400-wide shareable image laid over the Peers Global template).
///
/// Design-rule exception (approved by the product owner for this marketing
/// image only): bold and italic display weights to match the template's
/// lettering. Never reuse these styles in functional UI.
abstract final class CongratsText {
  static const String _family = AppTypography.fontFamily;

  static const TextStyle name = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    color: AppColor.creativeNavy,
    height: 1.2,
  );

  static const TextStyle company = TextStyle(
    fontFamily: _family,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    color: AppColor.creativeNavy,
    height: 1.3,
  );

  static const TextStyle category = TextStyle(
    fontFamily: _family,
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    fontStyle: FontStyle.italic,
    height: 1.3,
  );

  static const TextStyle statNumber = TextStyle(
    fontFamily: _family,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
    height: 1,
  );
}
