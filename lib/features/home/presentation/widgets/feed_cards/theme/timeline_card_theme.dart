import 'package:flutter/material.dart';

/// Design tokens specifically crafted for the 17 Timeline Feed Widgets.
/// Follows the design specs from: PeersGlobal Unity — 17 Timeline Widget Designs.
class TimelineCardTheme {
  TimelineCardTheme._();

  // ── 1. Color Palette ────────────────────────────────────────────────────────
  /// Deep Ink Navy for headers, leadership badges, and celebration frames.
  static const Color navy = Color(0xFF101F3F);

  /// Primary action Blue for primary filled buttons.
  static const Color primaryBlue = Color(0xFF0B4EA2);
  static const Color actionBlue = primaryBlue;

  /// Crimson Red for urgent help, record cues, and "New" joiner ribbons.
  static const Color red = Color(0xFFD91E2A);
  static const Color alertRed = red;

  /// Recognition Gold for title rings, medals, anniversary seals, and accents.
  static const Color gold = Color(0xFFE4B24C);
  static const Color goldLight = Color(0xFFFBF4E4);
  static const Color goldBorder = Color(0xFFEED596);

  /// Feed mist color behind every widget.
  static const Color feedMist = Color(0xFFE3E8F1);
  static const Color mist = feedMist;

  /// Card surface container.
  static const Color cardWhite = Color(0xFFFFFFFF);

  /// Neutral texts & borders.
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);

  // ── 2. Layout & Metrics ─────────────────────────────────────────────────────
  /// Standard card width in the mobile feed.
  static const double cardWidth = 366.0;

  /// Standard card border curvature.
  static const double cardRadius = 22.0;

  /// Standard button height (never smaller than 44px touch target).
  static const double buttonHeight = 46.0;

  /// Standard button border radius.
  static const double buttonRadius = 14.0;

  /// Standard card outer margin.
  static const EdgeInsets cardMargin = EdgeInsets.symmetric(horizontal: 14, vertical: 8);

  // ── 3. Box Decorations ──────────────────────────────────────────────────────
  /// Standard card container decoration with soft elevation.
  static BoxDecoration cardDecoration({
    Color backgroundColor = cardWhite,
    Color borderColor = cardBorder,
    double radius = cardRadius,
  }) {
    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  /// Default pre-instantiated card decoration for convenience.
  static final BoxDecoration standardCardDecoration = cardDecoration();

  /// Default shadow list.
  static final List<BoxShadow> standardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];

  // ── 4. Standard Typography Tokens ───────────────────────────────────────────
  static const TextStyle titleLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: navy,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: navy,
  );

  static const TextStyle bodyRegular = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: textPrimary,
  );

  static const TextStyle captionStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textSecondary,
  );

  static const TextStyle buttonText = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );

  // ── 5. Standard Button Styles ───────────────────────────────────────────────
  static ButtonStyle get primaryButtonStyle => primaryFilledButtonStyle();

  /// Navy leadership / celebration card decoration.
  static BoxDecoration celebrationNavyDecoration({
    double radius = cardRadius,
  }) {
    return BoxDecoration(
      color: navy,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: gold.withValues(alpha: 0.6), width: 1.2),
      boxShadow: [
        BoxShadow(
          color: navy.withValues(alpha: 0.25),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  // ── 4. Standard Button Styles ───────────────────────────────────────────────
  static ButtonStyle primaryFilledButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: primaryBlue,
      foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, buttonHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(buttonRadius),
      ),
      elevation: 0,
      textStyle: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
    );
  }

  static ButtonStyle secondaryOutlinedButtonStyle({
    Color borderColor = const Color(0xFFCBD5E1),
    Color textColor = const Color(0xFF334155),
  }) {
    return OutlinedButton.styleFrom(
      foregroundColor: textColor,
      minimumSize: const Size(double.infinity, buttonHeight),
      side: BorderSide(color: borderColor, width: 1.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(buttonRadius),
      ),
      elevation: 0,
      textStyle: TextStyle(
        fontSize: 14.0,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
    );
  }
}
