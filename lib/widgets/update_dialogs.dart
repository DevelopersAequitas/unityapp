import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/app_changelog_service.dart';

/// UpdateDialogs - Displays force update and new features dialogs
class UpdateDialogs {
  /// Show force update dialog (cannot dismiss)
  /// User MUST update to continue using the app
  static Future<void> showForceUpdateDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String? appStoreUrl,
    required String? playStoreUrl,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible:
          false, // Force update cannot be dismissed by tapping outside
      builder: (BuildContext context) {
        return PopScope(
          canPop:
              false, // Force update cannot be dismissed using system back button
          child: Dialog(
            // backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomUpdateDialogWidget(
              appStoreUrl: appStoreUrl,
              playStoreUrl: playStoreUrl,
            ),
          ),
        );
      },
    );
  }

  /// Show new features update dialog (can dismiss)
  /// User CAN dismiss and use the app, but is prompted to update
  static Future<void> showNewFeaturesDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String? newFeaturesMessage,
    required String? appStoreUrl,
    required String? playStoreUrl,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true, // User can dismiss this dialog
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColor.successLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.new_releases,
                  color: AppColor.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColor.textHeading,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: TextStyle(
                  color: AppColor.textPrimary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              if (newFeaturesMessage != null &&
                  newFeaturesMessage.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColor.primary, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What\'s New:',
                        style: TextStyle(
                          color: AppColor.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        newFeaturesMessage,
                        style: TextStyle(
                          color: AppColor.primary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.warningLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColor.warning, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: AppColor.warning,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Update to get the latest features and improvements.',
                        style: TextStyle(color: AppColor.warning, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                'Maybe Later',
                style: TextStyle(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.success,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  _openStoreLink(appStoreUrl, playStoreUrl);
                },
                child: Text(
                  'Update',
                  style: TextStyle(
                    color: AppColor.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Open the appropriate app store link based on platform
  static Future<void> _openStoreLink(
    String? appStoreUrl,
    String? playStoreUrl,
  ) async {
    try {
      String? url;

      // Check platform and use appropriate store URL
      if (Platform.isIOS) {
        // iOS: Use App Store URL
        url =
            appStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      } else if (Platform.isAndroid) {
        // Android: Use Play Store URL
        url = playStoreUrl ?? AppEnvironment.playStoreUrl;
      } else {
        // Fallback for other platforms
        url =
            appStoreUrl ??
            playStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      }

      if (url.isNotEmpty) {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        } else {
          debugPrint('Could not launch URL: $url');
        }
      }
    } catch (e) {
      debugPrint('Error opening store link: $e');
    }
  }
}

class CustomUpdateDialogWidget extends StatefulWidget {
  final String? appStoreUrl;
  final String? playStoreUrl;

  const CustomUpdateDialogWidget({
    super.key,
    this.appStoreUrl,
    this.playStoreUrl,
  });

  @override
  State<CustomUpdateDialogWidget> createState() =>
      _CustomUpdateDialogWidgetState();
}

class _CustomUpdateDialogWidgetState extends State<CustomUpdateDialogWidget> {
  /// Fallback bullet points shown when API is unavailable
  static const List<String> _fallbackFeatures = [
    'Unified collaborations hub for managing deals and history',
    'Fast contact synchronization and privacy controls',
    'Polished user profile visuals and instant referral sharing',
  ];

  List<String> _features = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChangelogs();
  }

  /// Fetch the latest changelog features from the API.
  /// Falls back to [_fallbackFeatures] on error or empty response.
  Future<void> _loadChangelogs() async {
    try {
      final features = await AppChangelogService.fetchLatestFeatures();
      if (mounted) {
        setState(() {
          _features = features.isNotEmpty ? features : _fallbackFeatures;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[CustomUpdateDialogWidget] Error loading changelogs: $e');
      if (mounted) {
        setState(() {
          _features = _fallbackFeatures;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColor.darkCardBackground
        : AppColor.cardBackground;

    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColor.black.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Upper spaceship/rocket header
              _buildHeaderIllustration(context, isDark),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Text(
                        'Update Required',
                        style: TextStyle(
                          color: isDark ? AppColor.white : AppColor.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'For a better, faster, and more secure experience, install the latest version of the application.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark
                            ? AppColor.white.withValues(alpha: 0.7)
                            : AppColor.textSecondary,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Dynamic Feature Bullet Points ──────────────────────────
                    _isLoading
                        ? _buildLoadingBullets(isDark)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: _features
                                .map((f) => _buildBulletPoint(f, isDark))
                                .toList(),
                          ),

                    // ───────────────────────────────────────────────────────────
                    const SizedBox(height: 24),
                    // Update Application button (gradient matching design system)
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [AppColor.primary, AppColor.primaryLight],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primary.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          UpdateDialogs._openStoreLink(
                            widget.appStoreUrl,
                            widget.playStoreUrl,
                          );
                        },
                        child: Text(
                          'Update Application',
                          style: TextStyle(
                            color: AppColor.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.close,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Skeleton shimmer-like placeholders while the API call is in progress
  Widget _buildLoadingBullets(bool isDark) {
    return Column(
      children: List.generate(3, (index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '• ',
                style: TextStyle(
                  color: AppColor.primary.withValues(alpha: 0.4),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: (isDark ? AppColor.white : AppColor.textSecondary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  // Vary widths slightly to look natural
                  width: index == 1 ? 180 : 220,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeaderIllustration(BuildContext context, bool isDark) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        gradient: LinearGradient(
          colors: isDark
              ? [
                  AppColor.secondaryColor,
                  AppColor.secondaryColor,
                  AppColor.primary,
                ]
              : [
                  AppColor.primaryUltraLight,
                  AppColor.bgGradientTop,
                  AppColor.backgroundSecondary,
                ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Clouds at the bottom
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipPath(
              clipper: CloudClipper(),
              child: Container(
                height: 40,
                color: isDark
                    ? AppColor.darkCardBackground
                    : AppColor.cardBackground,
              ),
            ),
          ),

          // App Logo
          Center(
            child: SizedBox(
              width: 85,
              height: 85,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    AppAssets.peersGlobalLogo,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(
              color: AppColor.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isDark
                    ? AppColor.white.withValues(alpha: 0.7)
                    : AppColor.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CloudClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.1,
      size.height * 0.4,
      size.width * 0.25,
      size.height * 0.6,
    );
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.1,
      size.width * 0.75,
      size.height * 0.6,
    );
    path.quadraticBezierTo(
      size.width * 0.9,
      size.height * 0.4,
      size.width,
      size.height * 0.7,
    );
    path.lineTo(size.width, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
