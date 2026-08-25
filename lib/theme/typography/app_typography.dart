import 'package:flutter/material.dart';

import 'package:unity/theme/color/app_color.dart';

/// Centralized Responsive Typography System for the Unity App
///
/// This class provides standardized, responsive text styles for consistent
/// typography throughout the application. All font sizes use Sizer's .sp
/// units to scale appropriately across different screen sizes while
/// maintaining readability and accessibility.
///
/// Usage:
///   Text('Hello', style: AppTypography.headingLarge)
///   Text('World', style: AppTypography.body)
///   Text('Caption', style: AppTypography.caption.withColor(Colors.red))
///
/// The typography system follows a LinkedIn-like design with clean,
/// professional styling that works across all device sizes.
class AppTypography {
  AppTypography._(); // Private constructor to prevent instantiation

  // ============================================
  // RESPONSIVE BASE SIZES (Compact LinkedIn-like sizing)
  // ============================================
  // Compact but readable font sizes for a clean, professional appearance
  // Using moderate sp values for good readability across devices

  static double get _headingLargeSize => 20.0;
  static double get _headingMediumSize => 18.0;
  static double get _titleSize => 16.0;
  static double get _bodySize => 16.0;
  static double get _captionSize => 13.0;
  static double get _buttonSize => 16.0;

  // ============================================
  // HEADING STYLES
  // ============================================

  /// Heading Large - For main page titles, hero sections
  /// Responsive: ~24sp, Weight: Bold (w700)
  static TextStyle get headingLarge => TextStyle(
    fontSize: _headingLargeSize,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.2,
    letterSpacing: -0.5,
  );

  /// Heading Medium - For section titles, card headers
  /// Responsive: ~20sp, Weight: Bold (w700)
  static TextStyle get headingMedium => TextStyle(
    fontSize: _headingMediumSize,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.3,
    letterSpacing: -0.3,
  );

  /// Title - For subsection titles, list headers, AppBar
  /// Responsive: ~18sp, Weight: SemiBold (w600)
  static TextStyle get title => TextStyle(
    fontSize: _titleSize,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.4,
  );

  /// Title Small - For smaller titles
  /// Responsive: ~11sp, Weight: SemiBold (w600)
  static TextStyle get titleSmall => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.4,
  );

  // ============================================
  // BODY TEXT STYLES
  // ============================================

  /// Body - Primary content text
  /// Responsive: ~14sp, Weight: Regular (w400)
  static TextStyle get body => TextStyle(
    fontSize: _bodySize,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  /// Body Medium - Secondary content text
  /// Responsive: ~11sp, Weight: Regular (w400)
  static TextStyle get bodyMedium => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  /// Body Small - Tertiary content, metadata
  /// Responsive: ~10sp, Weight: Regular (w400)
  static TextStyle get bodySmall => TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.5,
  );

  // ============================================
  // CAPTION STYLES
  // ============================================

  /// Caption - Helper text, timestamps, metadata
  /// Responsive: ~12sp, Weight: Regular (w400)
  static TextStyle get caption => TextStyle(
    fontSize: _captionSize,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  /// Caption Small - Very small helper text
  /// Responsive: ~9sp, Weight: Regular (w400)
  static TextStyle get captionSmall => TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textTertiary,
    height: 1.4,
  );

  // ============================================
  // BUTTON TEXT STYLES
  // ============================================

  /// Button - Primary button text
  /// Responsive: ~15sp, Weight: SemiBold (w600)
  static TextStyle get button => TextStyle(
    fontSize: _buttonSize,
    fontWeight: FontWeight.w600,
    color: AppColor.textOnPrimary,
    height: 1.4,
  );

  /// Button Small - Secondary/small button text
  /// Responsive: ~10sp, Weight: SemiBold (w600)
  static TextStyle get buttonSmall => TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textOnPrimary,
    height: 1.4,
  );

  /// Button Outline - For outlined/text buttons
  /// Responsive: ~12sp, Weight: SemiBold (w600)
  static TextStyle get buttonOutline => TextStyle(
    fontSize: _buttonSize,
    fontWeight: FontWeight.w600,
    color: AppColor.primary,
    height: 1.4,
  );

  // ============================================
  // LABEL STYLES
  // ============================================

  /// Label - Form labels, section headers
  /// Responsive: ~11sp, Weight: SemiBold (w600)
  static TextStyle get label => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Label Medium - Medium-sized labels
  /// Responsive: ~10sp, Weight: Medium (w500)
  static TextStyle get labelMedium => TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Label Small - Small labels, chips
  /// Responsive: ~9sp, Weight: Medium (w500)
  static TextStyle get labelSmall => TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // INPUT FIELD STYLES
  // ============================================

  /// Input - Text input field content
  /// Responsive: ~12sp, Weight: Regular (w400)
  static TextStyle get input => TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    color: AppColor.inputText,
    height: 1.5,
  );

  /// Input Label - Input field labels
  /// Responsive: ~11sp, Weight: Medium (w500)
  static TextStyle get inputLabel => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Input Hint - Placeholder text
  /// Responsive: ~12sp, Weight: Regular (w400)
  static TextStyle get inputHint => TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    color: AppColor.inputPlaceholder,
    height: 1.5,
  );

  // ============================================
  // APP BAR STYLES
  // ============================================

  /// AppBar Title - Navigation bar titles
  /// Responsive: ~14sp, Weight: SemiBold (w600)
  static TextStyle get appBarTitle => TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w800,
    color: AppColor.textHeading,
    height: 1.3,
  );

  /// AppBar Subtitle - Navigation bar subtitles
  /// Responsive: ~10sp, Weight: Regular (w400)
  static TextStyle get appBarSubtitle => TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // TAB & NAVIGATION STYLES
  // ============================================

  /// Tab Label - Tab bar labels
  /// Responsive: ~11sp, Weight: SemiBold (w600)
  static TextStyle get tabLabel => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Tab Label Selected - Active tab labels
  /// Responsive: ~11sp, Weight: Bold (w700)
  static TextStyle get tabLabelSelected => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w700,
    color: AppColor.primary,
    height: 1.4,
  );

  /// Bottom Nav Label - Bottom navigation labels
  /// Responsive: ~9sp, Weight: Medium (w500)
  static TextStyle get bottomNavLabel => TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // LIST ITEM STYLES
  // ============================================

  /// List Title - List item primary text
  /// Responsive: ~12sp, Weight: Medium (w500)
  static TextStyle get listTitle => TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// List Subtitle - List item secondary text
  /// Responsive: ~10sp, Weight: Regular (w400)
  static TextStyle get listSubtitle => TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // CARD STYLES
  // ============================================

  /// Card Title - Card headers
  /// Responsive: ~13sp, Weight: SemiBold (w600)
  static TextStyle get cardTitle => TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.4,
  );

  /// Card Subtitle - Card subheaders
  /// Responsive: ~11sp, Weight: Regular (w400)
  static TextStyle get cardSubtitle => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  /// Card Body - Card content text
  /// Responsive: ~11sp, Weight: Regular (w400)
  static TextStyle get cardBody => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  // ============================================
  // DIALOG STYLES
  // ============================================

  /// Dialog Title - Dialog/modal headers
  /// Responsive: ~14sp, Weight: Bold (w700)
  static TextStyle get dialogTitle => TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.3,
  );

  /// Dialog Body - Dialog content
  /// Responsive: ~12sp, Weight: Regular (w400)
  static TextStyle get dialogBody => TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  // ============================================
  // SPECIAL STYLES
  // ============================================

  /// Link - Clickable text links
  /// Responsive: ~12sp, Weight: Medium (w500)
  static TextStyle get link => TextStyle(
    fontSize: 15.0,
    fontWeight: FontWeight.w500,
    color: AppColor.primary,
    height: 1.5,
    decoration: TextDecoration.underline,
    decorationColor: AppColor.primary,
  );

  /// Badge - Badge/chip text
  /// Responsive: ~9sp, Weight: SemiBold (w600)
  static TextStyle get badge => TextStyle(
    fontSize: 11.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textOnPrimary,
    height: 1.2,
  );

  /// Counter - Numeric counters, badges
  /// Responsive: ~9sp, Weight: Bold (w700)
  static TextStyle get counter => TextStyle(
    fontSize: 11.0,
    fontWeight: FontWeight.w700,
    color: AppColor.textOnPrimary,
    height: 1.2,
  );

  /// Empty State Title - Empty/error state headings
  /// Responsive: ~13sp, Weight: SemiBold (w600)
  static TextStyle get emptyStateTitle => TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  /// Empty State Body - Empty/error state descriptions
  /// Responsive: ~11sp, Weight: Regular (w400)
  static TextStyle get emptyStateBody => TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    color: AppColor.textTertiary,
    height: 1.5,
  );

  // ============================================
  // LEGACY SUPPORT (Deprecated - use new names)
  // ============================================

  @Deprecated('Use headingLarge instead')
  static TextStyle get h1 => headingLarge;

  @Deprecated('Use headingMedium instead')
  static TextStyle get h2 => headingMedium;

  @Deprecated('Use title instead')
  static TextStyle get h3 => title;

  @Deprecated('Use title instead')
  static TextStyle get h4 => title;

  @Deprecated('Use titleSmall instead')
  static TextStyle get h5 => titleSmall;

  @Deprecated('Use body instead')
  static TextStyle get bodyLarge => body;

  @Deprecated('Use bodySmall instead')
  static TextStyle get subtitle => bodySmall;

  @Deprecated('Use captionSmall instead')
  static TextStyle get subtitleSmall => captionSmall;

  static TextStyle? get subheading => null;

  static TextStyle? get heading3 => null;
}

/// Extension methods for TextStyle customization
///
/// Usage:
///   AppTypography.body.withColor(Colors.red)
///   AppTypography.title.semiBold
///   AppTypography.caption.withValues(alpha:0.7)
extension TextStyleExtension on TextStyle {
  /// Apply a custom color
  TextStyle withColor(Color color) => copyWith(color: color);

  /// Apply custom opacity to the color
  TextStyle withOpacity(double opacity) =>
      copyWith(color: color?.withValues(alpha: opacity));

  /// Apply custom font size (use sparingly, prefer predefined styles)
  TextStyle withSize(double size) => copyWith(fontSize: size);

  /// Apply custom font weight
  TextStyle withWeight(FontWeight weight) => copyWith(fontWeight: weight);

  /// Apply custom line height
  TextStyle withHeight(double height) => copyWith(height: height);

  /// Apply custom letter spacing
  TextStyle withLetterSpacing(double spacing) =>
      copyWith(letterSpacing: spacing);

  // Common weight shortcuts
  TextStyle get thin => copyWith(fontWeight: FontWeight.w100);
  TextStyle get extraLight => copyWith(fontWeight: FontWeight.w200);
  TextStyle get light => copyWith(fontWeight: FontWeight.w300);
  TextStyle get regular => copyWith(fontWeight: FontWeight.w400);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get bold => copyWith(fontWeight: FontWeight.w700);
  TextStyle get extraBold => copyWith(fontWeight: FontWeight.w800);
  TextStyle get black => copyWith(fontWeight: FontWeight.w900);

  // Common color shortcuts using AppColor
  TextStyle get primary => copyWith(color: AppColor.textPrimary);
  TextStyle get secondary => copyWith(color: AppColor.textSecondary);
  TextStyle get tertiary => copyWith(color: AppColor.textTertiary);
  TextStyle get heading => copyWith(color: AppColor.textHeading);
  TextStyle get onPrimary => copyWith(color: AppColor.textOnPrimary);
  TextStyle get error => copyWith(color: AppColor.error);
  TextStyle get success => copyWith(color: AppColor.success);
  TextStyle get warning => copyWith(color: AppColor.warning);
  TextStyle get brandPrimary => copyWith(color: AppColor.primary);

  // Text decoration shortcuts
  TextStyle get underlined => copyWith(decoration: TextDecoration.underline);
  TextStyle get lineThrough => copyWith(decoration: TextDecoration.lineThrough);
  TextStyle get noDecoration => copyWith(decoration: TextDecoration.none);

  // Overflow handling
  TextStyle get ellipsis => copyWith(overflow: TextOverflow.ellipsis);

  // Font style shortcuts
  TextStyle get italic => copyWith(fontStyle: FontStyle.italic);
}

/// Responsive typography helper class
///
/// Provides utilities for handling text scaling and responsive sizing
class ResponsiveTypography {
  ResponsiveTypography._();

  /// Get appropriate font size that respects both screen size and accessibility
  /// [baseSize] - The base font size in logical pixels
  /// [context] - BuildContext for MediaQuery access
  /// [minScale] - Minimum scale factor (default 0.8)
  /// [maxScale] - Maximum scale factor (default 1.5)
  static double getResponsiveFontSize(
    BuildContext context,
    double baseSize, {
    double minScale = 0.8,
    double maxScale = 1.5,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final textScaleFactor = mediaQuery.textScaler.scale(1.0);

    // Clamp the text scale factor to prevent extreme sizes
    final clampedScale = textScaleFactor.clamp(minScale, maxScale);

    return baseSize * clampedScale;
  }

  /// Check if the device has large text enabled (accessibility)
  static bool hasLargeText(BuildContext context) {
    final textScaleFactor = MediaQuery.of(context).textScaler.scale(1.0);
    return textScaleFactor > 1.3;
  }

  /// Check if the device is a small screen
  static bool isSmallScreen(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width < 360;
  }

  /// Check if the device is a large screen (tablet)
  static bool isLargeScreen(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 600;
  }
}
