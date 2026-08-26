import 'package:flutter/material.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';

class AppColorUtils {
  static Color getColor(String configKey, int fallbackValue) {
    try {
      final hexString = AppConfigService.instance.getAppInfo(configKey);
      if (hexString != null && hexString is String) {
        final cleanHex = hexString.replaceAll('#', '').trim();
        if (cleanHex.length == 6) {
          return Color(int.parse('FF$cleanHex', radix: 16));
        } else if (cleanHex.length == 8) {
          return Color(int.parse(cleanHex, radix: 16));
        }
      }
    } catch (_) {}

    if (AppEnvironment.product == Product.fampreneur) {
      switch (configKey) {
        case 'primary_color': return const Color(0xFF6A1B9A);
        case 'primary_dark_color': return const Color(0xFF5700AD);
        case 'primary_light_color': return const Color(0xFF9C27B0);
        case 'primary_ultra_light_color': return const Color(0xFFE8F5E9);
        case 'secondary_color': return const Color(0xFF454545);
        case 'secondary_light_color': return const Color(0xFF616161);
        case 'background_color': return const Color(0xFFF5F7FA);
        case 'background_light_color': return const Color(0xFFF8F9FA);
        case 'background_secondary_color': return const Color(0xFFF5F7FA);
        case 'background_dark_color': return const Color(0xFFF0F2F5);
        case 'card_background_color': return const Color(0xFFFFFFFF);
        case 'card_border_color': return const Color(0xFFE5E7EB);
        case 'text_primary_color': return const Color(0xFF272527);
        case 'text_secondary_color': return const Color(0xFF6B7280);
      }
    } else if (AppEnvironment.product == Product.greenpreneur) {
      switch (configKey) {
        case 'primary_color': return const Color(0xFF0F8307);
        case 'primary_dark_color': return const Color(0xFF1B5E20);
        case 'primary_light_color': return const Color(0xFF81C784);
        case 'primary_ultra_light_color': return const Color(0xFFE8F5E9);
        case 'secondary_color': return const Color(0xFF0F172A);
        case 'secondary_light_color': return const Color(0xFF475569);
        case 'background_color': return const Color(0xFFF5F7FA);
        case 'background_light_color': return const Color(0xFFF8F9FA);
        case 'background_secondary_color': return const Color(0xFFF5F7FA);
        case 'background_dark_color': return const Color(0xFFF0F2F5);
        case 'card_background_color': return const Color(0xFFFFFFFF);
        case 'card_border_color': return const Color(0xFFE5E7EB);
        case 'text_primary_color': return const Color(0xFF1F2937);
        case 'text_secondary_color': return const Color(0xFF6B7280);
      }
    } else {
      switch (configKey) {
        case 'primary_color': return const Color(0xFF0047AB);
        case 'primary_dark_color': return const Color(0xFF003380);
        case 'primary_light_color': return const Color(0xFF1E6BC7);
        case 'primary_ultra_light_color': return const Color(0xFFE6F0FA);
        case 'secondary_color': return const Color(0xFF1E293B);
        case 'secondary_light_color': return const Color(0xFF475569);
        case 'background_color': return const Color(0xFFFFFFFF);
        case 'background_light_color': return const Color(0xFFF8F9FA);
        case 'background_secondary_color': return const Color(0xFFF5F7FA);
        case 'background_dark_color': return const Color(0xFFF0F2F5);
        case 'card_background_color': return const Color(0xFFFFFFFF);
        case 'card_border_color': return const Color(0xFFE5E7EB);
        case 'text_primary_color': return const Color(0xFF1F2937);
        case 'text_secondary_color': return const Color(0xFF6B7280);
      }
    }
    return Color(fallbackValue);
  }
}

class AppColor {
  AppColor._();

  static int get _defaultPrimaryInt {
    if (AppEnvironment.product == Product.fampreneur) return 0xFF6A1B9A;
    if (AppEnvironment.product == Product.greenpreneur) return 0xFF0F8307;
    return 0xFF0047AB;
  }
  static int get _defaultPrimaryDarkInt {
    if (AppEnvironment.product == Product.fampreneur) return 0xFF5700AD;
    if (AppEnvironment.product == Product.greenpreneur) return 0xFF1B5E20;
    return 0xFF003380;
  }
  static int get _defaultPrimaryLightInt {
    if (AppEnvironment.product == Product.fampreneur) return 0xFF9C27B0;
    if (AppEnvironment.product == Product.greenpreneur) return 0xFF81C784;
    return 0xFF1E6BC7;
  }
  static int get _defaultPrimaryUltraLightInt {
    if (AppEnvironment.product == Product.fampreneur) return 0xFFE8F5E9;
    if (AppEnvironment.product == Product.greenpreneur) return 0xFFE8F5E9;
    return 0xFFE6F0FA;
  }

  // ============================================
  // PRIMARY BRAND COLORS
  // ============================================
  static Color get primary => AppColorUtils.getColor('primary_color', _defaultPrimaryInt);
  static Color get primaryDark => AppColorUtils.getColor('primary_dark_color', _defaultPrimaryDarkInt);
  static Color get primaryLight => AppColorUtils.getColor('primary_light_color', _defaultPrimaryLightInt);
  static Color get primaryUltraLight => AppColorUtils.getColor('primary_ultra_light_color', _defaultPrimaryUltraLightInt);

  // Legacy support (keeping for backward compatibility)
  static Color get buttonbackgroundcolor => primary;
  static Color get primaryColor => primary;

  // ============================================
  // SECONDARY COLORS
  // ============================================
  static Color get secondary => AppColorUtils.getColor('secondary_color', 0xFF1E293B);
  static Color get secondaryLight => AppColorUtils.getColor('secondary_light_color', 0xFF475569);

  static Color get secondaryColor => secondary;
  static Color get headingtext => textHeading;

  // ============================================
  // BACKGROUND COLORS
  // ============================================
  static Color get background => AppColorUtils.getColor('background_color', 0xFFFFFFFF);
  static Color get backgroundLight => AppColorUtils.getColor('background_light_color', 0xFFF8F9FA);
  static Color get backgroundSecondary => AppColorUtils.getColor('background_secondary_color', 0xFFF5F7FA);
  static Color get backgroundDark => AppColorUtils.getColor('background_dark_color', 0xFFF0F2F5);

  // ============================================
  // SCREEN BACKGROUND GRADIENT
  // ============================================
  static const bgGradientTop = Color(0xFFEAF1FB); // light primary tint
  static const bgGradientMid = Color(0xFFEEF3FA);
  static const bgGradientBottom = Color(0xFFF5F7FA); // = backgroundSecondary

  static const screenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.30, 1.0],
    colors: [bgGradientTop, bgGradientMid, bgGradientBottom],
  );

  // ============================================
  // CARD COLORS
  // ============================================
  static Color get cardBackground => AppColorUtils.getColor('card_background_color', 0xFFFFFFFF);
  static const cardBackgroundElevated = Color(0xFFFFFFFF); // Elevated cards
  static const darkCardBackground = Color(0xFF18181C); // Premium slate/charcoal dark card background
  static Color get cardBorder => AppColorUtils.getColor('card_border_color', 0xFFE5E7EB);
  static const cardShadow = Color(0x1A000000); // Subtle shadow

  // ============================================
  // TEXT COLORS
  // ============================================
  static Color get textPrimary => AppColorUtils.getColor('text_primary_color', 0xFF1F2937);
  static Color get textSecondary => AppColorUtils.getColor('text_secondary_color', 0xFF6B7280);
  static const textTertiary = Color(0xFF9CA3AF); // Tertiary text - light gray
  static const textDisabled = Color(0xFFD1D5DB); // Disabled text
  static const textOnPrimary = Color(0xFFFFFFFF); // White text on primary color
  static const textHeading = Color(0xFF111827); // Headings - very dark
  static const textBody = Color(0xFF374151); // Body text - dark gray

  // ============================================
  // BORDER COLORS
  // ============================================
  static Color get border => borderLight;
  static const borderLight = Color(0xFFE5E7EB); // Light borders
  static const borderMedium = Color(0xFFD1D5DB); // Medium borders
  static const borderDark = Color(0xFF9CA3AF); // Dark borders
  static Color get borderFocus => primary; // Focus border (primary color)

  // ============================================
  // INPUT FIELD COLORS
  // ============================================
  static const inputBackground = Color(0xFFFFFFFF); // Input background
  static const inputBorder = borderLight; // Input border
  static Color get inputBorderFocused => primary; // Focused input border
  static const inputPlaceholder = textTertiary; // Placeholder text
  static Color get inputText => textPrimary; // Input text color

  // ============================================
  // STATUS COLORS
  // ============================================
  static const success = Color(0xFF10B981); // Green for success
  static const successLight = Color(0xFFD1FAE5); // Light green background
  static const error = Color(0xFFEF4444); // Red for errors
  static const errorLight = Color(0xFFFEE2E2); // Light red background
  static const warning = Color(0xFFF59E0B); // Orange for warnings
  static const warningLight = Color(0xFFFEF3C7); // Light orange background
  static const info = Color(0xFF3B82F6); // Blue for info
  static const infoLight = Color(0xFFDBEAFE); // Light blue background

  // ============================================
  // BUTTON COLORS
  // ============================================
  static Color get buttonPrimary => primary;
  static Color get buttonPrimaryHover => primaryDark;
  static const buttonSecondary = Color(0xFFF3F4F6); // Secondary button background
  static Color get buttonSecondaryText => textPrimary;
  static const buttonDisabled = Color(0xFFE5E7EB); // Disabled button
  static const buttonDisabledText = textDisabled; // Disabled button text

  // ============================================
  // DIVIDER & SEPARATOR COLORS
  // ============================================
  static const divider = Color(0xFFE5E7EB); // Dividers
  static const dividerLight = Color(0xFFF3F4F6); // Light dividers

  // ============================================
  // SHADOW COLORS
  // ============================================
  static const shadowLight = Color(0x0A000000); // Light shadow (10% opacity)
  static const shadowMedium = Color(0x14000000); // Medium shadow (20% opacity)
  static const shadowDark = Color(0x1F000000); // Dark shadow (31% opacity)

  // ============================================
  // ICON COLORS
  // ============================================
  static Color get iconPrimary => textPrimary; // Primary icon color
  static Color get iconSecondary => textSecondary; // Secondary icon color
  static const iconTertiary = textTertiary; // Tertiary icon color
  static const iconOnPrimary = textOnPrimary; // Icon on primary background

  // ============================================
  // OVERLAY COLORS
  // ============================================
  static const overlay = Color(0x80000000); // Dark overlay (50% opacity)
  static const overlayLight = Color(0x40000000); // Light overlay (25% opacity)

  // ============================================
  // LEGACY SUPPORT
  // ============================================
  static const white = Colors.white;
  static const black = Colors.black;

  // ============================================
  // CHAT SPECIFIC COLORS (WhatsApp Style)
  // ============================================
  static const chatSentBubble = Color(0xFFE7FFDB); // WhatsApp light green
  static const chatReceivedBubble = Color(0xFFFFFFFF); // White for received
  static const chatBackground = Color(0xFFF2F2F2); // Dim white background
  // ============================================
  // POSTPAID / PAYWALL REDESIGN COLORS
  // ============================================
  static const postpaidRed = Color(0xFFE2121B);
  static const postpaidBannerGradStart = Color(0xFFE52920);
  static const postpaidBannerGradEnd = Color(0xFF9E0B0E);
  static const postpaidBg = Color(0xFFF8F9FB);
  static const postpaidGreyPillBg = Color(0xFFF1F3F6);
  static const postpaidBorder = Color(0xFFEEEEEE);
  static const postpaidPaidBg = Color(0xFFE8F7F0);
  static const postpaidPaidText = Color(0xFF138F5B);
  static const postpaidUnpaidBg = Color(0xFFFDF0ED);
  static const postpaidUnpaidText = Color(0xFFE2121B);
  static const postpaidIconBg = Color(0xFFECEFF3);
}
