import 'package:flutter/material.dart';

/// Standardized Avatar Sizes for the Unity App
/// 
/// This class provides consistent avatar sizes throughout the application.
/// All avatars should use these standard sizes for uniformity.
class AppAvatarSizes {
  AppAvatarSizes._(); // Private constructor to prevent instantiation

  // ============================================
  // AVATAR RADIUS SIZES
  // ============================================

  /// Small Avatar - For comments, small list items
  /// Radius: 16px (32px diameter)
  static const double small = 16.0;

  /// Medium Avatar - For post cards, list items, connection cards
  /// Radius: 24px (48px diameter) - STANDARD SIZE
  static const double medium = 24.0;

  /// Large Avatar - For profile cards, detail views, connection requests
  /// Radius: 28px (56px diameter)
  static const double large = 28.0;

  /// Extra Large Avatar - For profile headers, featured profiles
  /// Radius: 32px (64px diameter)
  static const double extraLarge = 32.0;

  /// Profile Header Avatar - For main profile pages
  /// Radius: 40px (80px diameter)
  static const double profileHeader = 40.0;

  // ============================================
  // LEGACY SIZES (for backward compatibility mapping)
  // ============================================

  /// Post Card Avatar - Maps to medium (24px)
  static const double postCard = medium;

  /// Connection Item Avatar - Maps to large (28px)
  static const double connectionItem = large;

  /// Drawer Avatar - Maps to extraLarge (32px)
  static const double drawer = extraLarge;

  // ============================================
  // HELPER METHODS
  // ============================================

  /// Get diameter from radius
  static double getDiameter(double radius) {
    return radius * 2;
  }

  /// Create a CircleAvatar with standard size
  static Widget create({
    required ImageProvider? image,
    double? size,
    Widget? child,
    Color? backgroundColor,
    String? defaultAsset,
  }) {
    final radius = size ?? medium;
    final backgroundImage = image ?? (defaultAsset != null ? AssetImage(defaultAsset) : null);
    
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Colors.grey.shade200,
      backgroundImage: backgroundImage,
      child: child,
    );
  }

  /// Create a CircleAvatar with network image support and fallback
  static Widget createWithFallback({
    String? imageUrl,
    String defaultAsset = 'assets/peersuser.png',
    double? size,
    Widget? child,
    Color? backgroundColor,
  }) {
    final radius = size ?? medium;
    final isNetworkImage = imageUrl != null && 
                          imageUrl.isNotEmpty && 
                          (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));
    
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Colors.grey.shade200,
      backgroundImage: isNetworkImage
          ? NetworkImage(imageUrl!) as ImageProvider
          : AssetImage(defaultAsset),
      child: child,
    );
  }
}






