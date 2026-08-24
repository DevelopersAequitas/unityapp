import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/app_changelog_service.dart';

/// StoreUpdateSheet - Native-style bottom sheet / dialog for store updates (Google Play & App Store).
///
/// Provides a blocking native store presentation for mandatory (force) updates,
/// and a dismissible bottom sheet for optional updates.
class StoreUpdateSheet extends StatefulWidget {
  final String? appStoreUrl;
  final String? playStoreUrl;
  final bool isForceUpdate;
  final String? currentVersion;
  final String? latestVersion;
  final String? releaseNotes;
  final List<String>? customFeatures;

  const StoreUpdateSheet({
    super.key,
    this.appStoreUrl,
    this.playStoreUrl,
    this.isForceUpdate = true,
    this.currentVersion,
    this.latestVersion,
    this.releaseNotes,
    this.customFeatures,
  });

  static bool _isShowing = false;

  /// Shows the native store update bottom sheet
  static Future<void> show(
    BuildContext context, {
    String? appStoreUrl,
    String? playStoreUrl,
    bool isForceUpdate = true,
    String? currentVersion,
    String? latestVersion,
    String? releaseNotes,
    List<String>? customFeatures,
  }) async {
    if (_isShowing) {
      debugPrint('[StoreUpdateSheet] Sheet is already presented. Skipping duplicate presentation.');
      return;
    }
    _isShowing = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        isDismissible: !isForceUpdate,
        enableDrag: !isForceUpdate,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.7),
        builder: (BuildContext context) {
          return PopScope(
            canPop: !isForceUpdate,
            child: StoreUpdateSheet(
              appStoreUrl: appStoreUrl,
              playStoreUrl: playStoreUrl,
              isForceUpdate: isForceUpdate,
              currentVersion: currentVersion,
              latestVersion: latestVersion,
              releaseNotes: releaseNotes,
              customFeatures: customFeatures,
            ),
          );
        },
      );
    } finally {
      _isShowing = false;
    }
  }

  /// Opens the native store (Google Play or Apple App Store) directly with fallback to web URL
  static Future<void> openStore({
    String? appStoreUrl,
    String? playStoreUrl,
  }) async {
    try {
      final isAndroid = Platform.isAndroid;
      final isIOS = Platform.isIOS;

      if (isAndroid) {
        final rawUrl = (playStoreUrl != null && playStoreUrl.trim().isNotEmpty)
            ? playStoreUrl.trim()
            : AppEnvironment.playStoreUrl;

        final webUri = Uri.parse(rawUrl);

        // Extract package name from URL if possible, otherwise use AppEnvironment.packageName
        String? targetPackage;
        if (webUri.queryParameters.containsKey('id')) {
          targetPackage = webUri.queryParameters['id'];
        } else if (rawUrl.contains('/apps/testing/')) {
          targetPackage = rawUrl.split('/apps/testing/').last.split('?').first;
        }
        targetPackage ??= AppEnvironment.packageName;

        // Prioritize official Google Play HTTPS App Link.
        // Android's App Link system binds 'play.google.com' directly to Google Play Store (com.android.vending),
        // preventing OEM app stores (Vivo V-Appstore, Xiaomi GetApps, Oppo App Market) from hijacking generic 'market://' intents.
        final googlePlayWebUri = Uri.parse(
          rawUrl.startsWith('http')
              ? rawUrl
              : 'https://play.google.com/store/apps/details?id=$targetPackage',
        );

        if (await canLaunchUrl(googlePlayWebUri)) {
          final launched = await launchUrl(
            googlePlayWebUri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        }

        // Fallback to market URI only if direct Google Play App Link fails
        final marketUri = Uri.parse('market://details?id=$targetPackage');
        if (await canLaunchUrl(marketUri)) {
          await launchUrl(marketUri, mode: LaunchMode.externalApplication);
          return;
        }
      } else if (isIOS) {
        final rawUrl = (appStoreUrl != null && appStoreUrl.trim().isNotEmpty)
            ? appStoreUrl.trim()
            : AppEnvironment.appStoreUrl;
        final storeId = AppEnvironment.appStoreId;
        final itmsUri = Uri.parse(
          'itms-apps://itunes.apple.com/app/id$storeId',
        );
        final webUri = Uri.parse(rawUrl);

        if (await canLaunchUrl(itmsUri)) {
          final launched = await launchUrl(
            itmsUri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        }
        if (await canLaunchUrl(webUri)) {
          await launchUrl(webUri, mode: LaunchMode.externalApplication);
          return;
        }
      } else {
        final fallbackUrl =
            playStoreUrl ?? appStoreUrl ?? AppEnvironment.playStoreUrl;
        final uri = Uri.parse(fallbackUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      debugPrint('[StoreUpdateSheet] Error opening native store link: $e');
    }
  }

  @override
  State<StoreUpdateSheet> createState() => _StoreUpdateSheetState();
}

class _StoreUpdateSheetState extends State<StoreUpdateSheet> {
  static const List<String> _defaultFeatures = [
    'Performance improvements and critical bug fixes',
    'Enhanced security and real-time networking tools',
    'Streamlined peer collaboration and business impact tracking',
  ];

  List<String> _features = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFeatures();
  }

  Future<void> _loadFeatures() async {
    // 1. Check custom features passed directly
    if (widget.customFeatures != null && widget.customFeatures!.isNotEmpty) {
      if (mounted) {
        setState(() {
          _features = widget.customFeatures!;
          _isLoading = false;
        });
      }
      return;
    }

    // 2. Check release notes passed from backend API
    if (widget.releaseNotes != null && widget.releaseNotes!.trim().isNotEmpty) {
      final parsedNotes = widget.releaseNotes!
          .split(RegExp(r'[\r\n]+'))
          .map((e) => e.replaceAll(RegExp(r'^[•\-\*\d+\.]\s*'), '').trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsedNotes.isNotEmpty && mounted) {
        setState(() {
          _features = parsedNotes;
          _isLoading = false;
        });
        return;
      }
    }

    // 3. Load from backend changelog API
    try {
      final features = await AppChangelogService.fetchLatestFeatures();
      if (mounted) {
        setState(() {
          _features = features.isNotEmpty ? features : _defaultFeatures;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _features = _defaultFeatures;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAndroid = Platform.isAndroid;
    final isIOS = Platform.isIOS;

    final appName = AppEnvironment.appName;
    final storeName = isIOS ? 'App Store' : 'Google Play';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // App Header Card (Native Store Style)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // App Icon with rounded squircle
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AppAssets.getDynamicLogo(fit: BoxFit.contain),
                ),
              ),
              const SizedBox(width: 14),

              // Title, Publisher, Rating
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Community Of Collaboration ',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isForceUpdate
                                ? const Color(0xFFFEF2F2)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: widget.isForceUpdate
                                  ? const Color(0xFFFECACA)
                                  : const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Text(
                            widget.isForceUpdate
                                ? 'Mandatory Update'
                                : 'Update Available',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: widget.isForceUpdate
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF2563EB),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isIOS ? Icons.apple : Icons.shop_two_outlined,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          storeName,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Close icon (only for optional updates)
              if (!widget.isForceUpdate)
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 18),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 20),

          // Version Info Pill
          if (widget.currentVersion != null || widget.latestVersion != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF475569)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (widget.currentVersion != null)
                    Text(
                      'Installed: v${widget.currentVersion}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: Colors.grey,
                  ),
                  if (widget.latestVersion != null)
                    Text(
                      'Latest: v${widget.latestVersion}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColor.primary,
                      ),
                    ),
                ],
              ),
            ),

          const SizedBox(height: 18),

          // What's New Title
          Text(
            "What's New in this Release",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 10),

          // What's New Feature List
          if (_isLoading)
            Column(
              children: List.generate(
                3,
                (_) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            )
          else
            ..._features.map((feature) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        size: 12,
                        color: AppColor.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        feature,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 24),

          // Primary Store CTA Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isAndroid
                    ? const Color(0xFF01875F) // Google Play Green
                    : const Color(0xFF0071E3), // Apple Store Blue
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                StoreUpdateSheet.openStore(
                  appStoreUrl: widget.appStoreUrl,
                  playStoreUrl: widget.playStoreUrl,
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isIOS ? Icons.apple : Icons.play_arrow_rounded,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isIOS ? 'Update on App Store' : 'Update on Google Play',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Secondary "Not Now" button (Only for optional updates)
          if (!widget.isForceUpdate) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Not Now',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
