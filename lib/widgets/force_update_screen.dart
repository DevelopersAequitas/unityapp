import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/constants/app_assets.dart';

/// ForceUpdateScreen - Modern OTT-style update experience
class ForceUpdateScreen extends StatefulWidget {
  final String? appStoreUrl;
  final String? playStoreUrl;
  final String latestVersion;
  final String currentVersion;

  const ForceUpdateScreen({
    super.key,
    this.appStoreUrl,
    this.playStoreUrl,
    required this.latestVersion,
    required this.currentVersion,
  });

  @override
  State<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends State<ForceUpdateScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        body: Stack(
          children: [
            // Background with gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColor.background, AppColor.background],
                ),
              ),
            ),

            // Top decorative shape
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.primary.withValues(alpha: 0.1),
                ),
              ),
            ),

            // Bottom decorative shape
            Positioned(
              bottom: -80,
              left: -80,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.primaryDark.withValues(alpha: 0.2),
                ),
              ),
            ),

            // Main content
            SafeArea(
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // App Logo Section
                        Container(
                          width: size.width * 0.4,
                          height: size.width * 0.4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            color: AppColor.primary.withValues(alpha: 0.15),
                            border: Border.all(
                              color: AppColor.background.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: Image.asset(
                                AppAssets.peersGlobalLogo,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 48),

                        // Title
                        Text(
                          'Important Update',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(
                                context,
                              ).textTheme.headlineLarge?.copyWith(
                                color: AppColor.textHeading,
                                fontWeight: FontWeight.w900,
                                fontSize: 36,
                                letterSpacing: -0.5,
                              ) ??
                              const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: AppColor.textHeading,
                                letterSpacing: -0.5,
                              ),
                        ),

                        const SizedBox(height: 16),

                        // Subtitle
                        Text(
                          'A required app update is available',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),

                        const SizedBox(height: 48),

                        // Update Button
                        Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColor.primary.withValues(alpha: 0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: _isLoading
                                ? null
                                : () => _openStoreLink(),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'Update Now',
                                    style:
                                        Theme.of(
                                          context,
                                        ).textTheme.labelLarge?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 18,
                                          letterSpacing: 0.5,
                                        ) ??
                                        const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Info text
                        Text(
                          'This update is required to continue using the app',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColor.textTertiary,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 24,
                    left: 0,
                    right: 0,
                    child: Text(
                      'Version ${widget.latestVersion}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColor.textTertiary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openStoreLink() async {
    try {
      setState(() => _isLoading = true);

      String? url;

      if (Platform.isIOS) {
        url =
            widget.appStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      } else if (Platform.isAndroid) {
        url =
            widget.playStoreUrl ??
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else {
        url =
            widget.appStoreUrl ??
            'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
      }

      if (url.isNotEmpty) {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        } else {
          print('Could not launch URL: $url');
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      print('Error opening store link: $e');
      setState(() => _isLoading = false);
    }
  }
}
