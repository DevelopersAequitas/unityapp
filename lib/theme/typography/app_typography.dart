import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';

/// Centralized Typography System for the Unity App
/// 
/// This class provides standardized text styles for consistent
/// typography throughout the application.
class AppTypography {
  AppTypography._(); // Private constructor to prevent instantiation

  // ============================================
  // HEADING STYLES
  // ============================================

  /// Extra Large Heading - For main page titles
  /// Font Size: 28px, Weight: Bold (w700)
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.2,
    letterSpacing: -0.5,
  );

  /// Large Heading - For section titles
  /// Font Size: 24px, Weight: Bold (w700)
  static const TextStyle h2 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.3,
    letterSpacing: -0.3,
  );

  /// Medium Heading - For card titles, AppBar titles
  /// Font Size: 20px, Weight: Bold (w700)
  static const TextStyle h3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColor.textHeading,
    height: 1.3,
  );

  /// Small Heading - For subsection titles
  /// Font Size: 18px, Weight: SemiBold (w600)
  static const TextStyle h4 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.4,
  );

  /// Extra Small Heading - For labels and small titles
  /// Font Size: 16px, Weight: SemiBold (w600)
  static const TextStyle h5 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.4,
  );

  // ============================================
  // BODY TEXT STYLES
  // ============================================

  /// Large Body Text - For important content
  /// Font Size: 16px, Weight: Regular (w400)
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  /// Medium Body Text - For standard content (default)
  /// Font Size: 15px, Weight: Regular (w400)
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  /// Small Body Text - For secondary content
  /// Font Size: 14px, Weight: Regular (w400)
  static const TextStyle bodySmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColor.textBody,
    height: 1.5,
  );

  // ============================================
  // LABEL STYLES
  // ============================================

  /// Label Text - For form labels, section headers
  /// Font Size: 14px, Weight: SemiBold (w600)
  static const TextStyle label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Label Medium - For medium-sized labels
  /// Font Size: 13px, Weight: Medium (w500)
  static const TextStyle labelMedium = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Label Small - For small labels, captions
  /// Font Size: 12px, Weight: Medium (w500)
  static const TextStyle labelSmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // BUTTON TEXT STYLES
  // ============================================

  /// Button Text - For buttons
  /// Font Size: 16px, Weight: SemiBold (w600)
  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColor.textOnPrimary,
    height: 1.4,
  );

  /// Button Text Small - For small buttons
  /// Font Size: 14px, Weight: SemiBold (w600)
  static const TextStyle buttonSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColor.textOnPrimary,
    height: 1.4,
  );

  // ============================================
  // CAPTION & HELPER TEXT STYLES
  // ============================================

  /// Caption - For captions, helper text
  /// Font Size: 12px, Weight: Regular (w400)
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  /// Caption Small - For very small helper text
  /// Font Size: 11px, Weight: Regular (w400)
  static const TextStyle captionSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColor.textTertiary,
    height: 1.4,
  );

  // ============================================
  // INPUT FIELD STYLES
  // ============================================

  /// Input Text - For text input fields
  /// Font Size: 16px, Weight: Regular (w400)
  static const TextStyle input = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColor.inputText,
    height: 1.5,
  );

  /// Input Label - For input field labels
  /// Font Size: 14px, Weight: Medium (w500)
  static const TextStyle inputLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Input Hint - For input placeholders
  /// Font Size: 16px, Weight: Regular (w400)
  static const TextStyle inputHint = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColor.inputPlaceholder,
    height: 1.5,
  );

  // ============================================
  // SUBTITLE STYLES
  // ============================================

  /// Subtitle - For subtitles under headings
  /// Font Size: 14px, Weight: Regular (w400)
  static const TextStyle subtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.5,
  );

  /// Subtitle Small - For small subtitles
  /// Font Size: 12px, Weight: Regular (w400)
  static const TextStyle subtitleSmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.5,
  );

  // ============================================
  // APP BAR STYLES
  // ============================================

  /// AppBar Title - For AppBar titles
  /// Font Size: 18px, Weight: SemiBold (w600)
  static const TextStyle appBarTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColor.textHeading,
    height: 1.3,
  );

  /// AppBar Subtitle - For AppBar subtitles
  /// Font Size: 12px, Weight: Regular (w400)
  static const TextStyle appBarSubtitle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // TAB STYLES
  // ============================================

  /// Tab Label - For tab labels
  /// Font Size: 15px, Weight: SemiBold (w600)
  static const TextStyle tabLabel = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// Tab Label Selected - For selected tab labels
  /// Font Size: 15px, Weight: Bold (w700)
  static const TextStyle tabLabelSelected = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColor.buttonbackgroundcolor,
    height: 1.4,
  );

  // ============================================
  // LIST ITEM STYLES
  // ============================================

  /// List Title - For list item titles
  /// Font Size: 15px, Weight: Medium (w500)
  static const TextStyle listTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColor.textPrimary,
    height: 1.4,
  );

  /// List Subtitle - For list item subtitles
  /// Font Size: 13px, Weight: Regular (w400)
  static const TextStyle listSubtitle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColor.textSecondary,
    height: 1.4,
  );

  // ============================================
  // UTILITY METHODS
  // ============================================

  /// Apply a color to any text style
  static TextStyle withColor(TextStyle style, Color color) {
    return style.copyWith(color: color);
  }

  /// Apply a font weight to any text style
  static TextStyle withWeight(TextStyle style, FontWeight weight) {
    return style.copyWith(fontWeight: weight);
  }

  /// Apply a font size to any text style
  static TextStyle withSize(TextStyle style, double size) {
    return style.copyWith(fontSize: size);
  }
}






