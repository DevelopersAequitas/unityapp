import 'package:flutter/material.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';

class DynamicColor extends Color {
  final String configKey;
  final int fallbackValue;

  const DynamicColor(this.configKey, this.fallbackValue) : super(fallbackValue);

  @override
  int get value {
    try {
      final hexString = AppConfigService.instance.getAppInfo(configKey);
      if (hexString != null && hexString is String) {
        final cleanHex = hexString.replaceAll('#', '').trim();
        if (cleanHex.length == 6) {
          return int.parse('FF$cleanHex', radix: 16);
        } else if (cleanHex.length == 8) {
          return int.parse(cleanHex, radix: 16);
        }
      }
    } catch (_) {
      // Fallback on formatting/parsing issues
    }

    // Dynamic fallback when server config is not ready or fails
    if (AppEnvironment.product == Product.greenpreneur) {
      switch (configKey) {
        case 'primary_color':
          return 0xFF44A268; // Greenpreneur Green
        case 'primary_dark_color':
          return 0xFF1B5E20;
        case 'primary_light_color':
          return 0xFF81C784;
        case 'primary_ultra_light_color':
          return 0xFFE8F5E9;
        case 'secondary_color':
          return 0xFF0F172A;
        case 'secondary_light_color':
          return 0xFF475569;
        case 'background_color':
          return 0xFFF5F7FA;
        case 'background_light_color':
          return 0xFFF8F9FA;
        case 'background_secondary_color':
          return 0xFFF5F7FA;
        case 'background_dark_color':
          return 0xFFF0F2F5;
        case 'card_background_color':
          return 0xFFFFFFFF;
        case 'card_border_color':
          return 0xFFE5E7EB;
        case 'text_primary_color':
          return 0xFF466186;
        case 'text_secondary_color':
          return 0xFF6B7280;
      }
    }

    return fallbackValue;
  }
}

class AppColor {
  // ============================================
  // PRIMARY BRAND COLORS
  // ============================================
  static const primary = DynamicColor('primary_color', 0xFF0047AB); // Primary brand blue
  static const primaryDark = DynamicColor('primary_dark_color', 0xFF003380); // Darker shade for hover/pressed states
  static const primaryLight = DynamicColor('primary_light_color', 0xFF1E6BC7); // Lighter shade for highlights
  static const primaryUltraLight = DynamicColor('primary_ultra_light_color', 0xFFE6F0FA); // Very light for backgrounds

  // Legacy support (keeping for backward compatibility)
  static const buttonbackgroundcolor = primary;
  static const primaryColor = primary;

  // ============================================
  // SECONDARY COLORS
  // ============================================
  static const secondary = DynamicColor('secondary_color', 0xFF0D3157); // Dark blue-gray
  static const secondaryLight = DynamicColor('secondary_light_color', 0xFF1A4A7A); // Lighter secondary

  static const secondaryColor = secondary;
  static const headingtext = secondary;

  // ============================================
  // BACKGROUND COLORS
  // ============================================
  static const background = DynamicColor('background_color', 0xFFFFFFFF); // Pure white
  static const backgroundLight = DynamicColor('background_light_color', 0xFFF8F9FA); // Light gray background
  static const backgroundSecondary = DynamicColor('background_secondary_color', 0xFFF5F7FA); // Secondary background
  static const backgroundDark = DynamicColor('background_dark_color', 0xFFF0F2F5); // Slightly darker background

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
  static const cardBackground = DynamicColor('card_background_color', 0xFFFFFFFF); // White cards
  static const cardBackgroundElevated = Color(0xFFFFFFFF); // Elevated cards
  static const darkCardBackground = Color(0xFF18181C); // Premium slate/charcoal dark card background
  static const cardBorder = DynamicColor('card_border_color', 0xFFE5E7EB); // Light border for cards
  static const cardShadow = Color(0x1A000000); // Subtle shadow

  // ============================================
  // TEXT COLORS
  // ============================================
  static const textPrimary = DynamicColor('text_primary_color', 0xFF1F2937); // Main text - dark gray
  static const textSecondary = DynamicColor('text_secondary_color', 0xFF6B7280); // Secondary text - medium gray
  static const textTertiary = Color(0xFF9CA3AF); // Tertiary text - light gray
  static const textDisabled = Color(0xFFD1D5DB); // Disabled text
  static const textOnPrimary = Color(0xFFFFFFFF); // White text on primary color
  static const textHeading = Color(0xFF111827); // Headings - very dark
  static const textBody = Color(0xFF374151); // Body text - dark gray

  // ============================================
  // BORDER COLORS
  // ============================================
  static const borderLight = Color(0xFFE5E7EB); // Light borders
  static const borderMedium = Color(0xFFD1D5DB); // Medium borders
  static const borderDark = Color(0xFF9CA3AF); // Dark borders
  static const borderFocus = primary; // Focus border (primary color)

  // ============================================
  // INPUT FIELD COLORS
  // ============================================
  static const inputBackground = Color(0xFFFFFFFF); // Input background
  static const inputBorder = borderLight; // Input border
  static const inputBorderFocused = primary; // Focused input border
  static const inputPlaceholder = textTertiary; // Placeholder text
  static const inputText = textPrimary; // Input text color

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
  static const buttonPrimary = primary; // Primary button
  static const buttonPrimaryHover = primaryDark; // Primary button hover
  static const buttonSecondary = Color(
    0xFFF3F4F6,
  ); // Secondary button background
  static const buttonSecondaryText = textPrimary; // Secondary button text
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
  static const iconPrimary = textPrimary; // Primary icon color
  static const iconSecondary = textSecondary; // Secondary icon color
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
