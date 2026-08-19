import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/core/constants/app_environment.dart';

class GlobalPeerCertificateScreen extends StatefulWidget {
  final ProfileEntity profile;

  const GlobalPeerCertificateScreen({super.key, required this.profile});

  @override
  State<GlobalPeerCertificateScreen> createState() =>
      _GlobalPeerCertificateScreenState();
}

class _GlobalPeerCertificateScreenState
    extends State<GlobalPeerCertificateScreen> {
  final ProfileService _profileService = ProfileService();
  bool _isLoading = true;
  bool _isProcessing = false;
  Map<String, dynamic>? _certificateData;

  @override
  void initState() {
    super.initState();
    _fetchCertificate();
  }

  Future<void> _fetchCertificate() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _profileService.getMyGlobalPeerCertificate();
      if (result['success'] == true && result['data'] != null) {
        setState(() {
          _certificateData = result['data'] as Map<String, dynamic>;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          AppSnackBar.show(
            context,
            message: result['message'] ?? 'Failed to load certificate.',
            type: SnackBarType.error,
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Error fetching certificate: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Future<void> _regenerateCertificate() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
    });

    try {
      final result = await _profileService.regenerateMyGlobalPeerCertificate();
      if (result['success'] == true && result['data'] != null) {
        setState(() {
          _certificateData = result['data'] as Map<String, dynamic>;
          _isProcessing = false;
        });
        if (mounted) {
          AppSnackBar.show(
            context,
            message: 'Certificate regenerated successfully!',
            type: SnackBarType.success,
          );
        }
      } else {
        setState(() {
          _isProcessing = false;
        });
        if (mounted) {
          AppSnackBar.show(
            context,
            message: result['message'] ?? 'Failed to regenerate certificate.',
            type: SnackBarType.error,
          );
        }
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Error regenerating certificate: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Future<String?> _downloadCertificateFile(String url) async {
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      return file.path;
    } catch (e) {
      debugPrint('Error downloading certificate file: $e');
    }
    return null;
  }

  Future<void> _downloadCertificate() async {
    final certificateUrl = _certificateData?['certificate_url']?.toString();
    if (certificateUrl == null || certificateUrl.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'Certificate URL not found.',
        type: SnackBarType.error,
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final String? path = await _downloadCertificateFile(certificateUrl);
      if (path == null) {
        throw Exception('Failed to download certificate image file.');
      }

      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('Gallery access denied.');
        }
      }

      await Gal.putImage(path);

      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Certificate saved to gallery successfully!',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Failed to save certificate: $e',
          type: SnackBarType.error,
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareCertificate() async {
    final certificateUrl = _certificateData?['certificate_url']?.toString();
    if (certificateUrl == null || certificateUrl.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'Certificate URL not found.',
        type: SnackBarType.error,
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final String? path = await _downloadCertificateFile(certificateUrl);
      if (path == null) {
        throw Exception('Failed to download certificate image file.');
      }

      if (!mounted) return;

      final String websiteLink = 'https://${AppEnvironment.appDomain}';
      final bool isFem = AppEnvironment.product == Product.fampreneur;
      final String hashtag = isFem
          ? '#Fempreneur'
          : (AppEnvironment.product == Product.greenpreneur
              ? '#Greenpreneur'
              : '#PeersGlobal');

      final displayName = isFem
          ? widget.profile.fullName.trim()
          : (widget.profile.fullName.trim().toLowerCase().startsWith('peer ')
              ? widget.profile.fullName.trim()
              : 'Peer ${widget.profile.fullName.trim()}');

      final appTitle = isFem
          ? 'Fempreneur Unity'
          : (AppEnvironment.product == Product.greenpreneur
              ? 'Greenpreneur Unity'
              : 'Peers Global Unity');

      await SharePlus.instance.share(
        ShareParams(
          text:
              'Verified Member Certification: Connect with $displayName on $appTitle! 🚀\n\n$websiteLink\n\n$hashtag #UnityMember #GlobalCommunity',
          files: [XFile(path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'Failed to share certificate: $e',
          type: SnackBarType.error,
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final certificateUrl = _certificateData?['certificate_url']?.toString();
    final isDownloadable = _certificateData?['is_downloadable'] == true;
    final isVerifiedPeer = _certificateData?['is_verified_peer'] == true;

    return Container(
      decoration: BoxDecoration(gradient: AppColor.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'GLOBAL PEER CERTIFICATE',
          isTransparent: true,
          useRoundedCorners: false,
          leading: IconButton(
            icon: const Icon(Iconsax.arrow_left_2),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            if (!_isLoading && _certificateData != null)
              IconButton(
                tooltip: 'Regenerate Certificate',
                icon: const Icon(Iconsax.refresh, color: Colors.black),
                onPressed: _isProcessing ? null : _regenerateCertificate,
              ),
          ],
        ),
        body: Stack(
          children: [
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_certificateData == null)
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 64,
                      color: AppColor.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load certificate data.',
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColor.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryPillButton(
                      onPressed: _fetchCertificate,
                      label: 'Retry',
                      minWidth: 120,
                      height: 40,
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (certificateUrl != null &&
                                certificateUrl.isNotEmpty)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.0),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.08,
                                      ),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                  border: Border.all(
                                    color: AppColor.borderLight,
                                    width: 1.0,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InteractiveViewer(
                                  minScale: 0.5,
                                  maxScale: 3.0,
                                  child: CachedNetworkImage(
                                    imageUrl: certificateUrl,
                                    placeholder: (context, url) =>
                                        const SizedBox(
                                          height: 300,
                                          child: Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        ),
                                    errorWidget: (context, url, error) =>
                                        Container(
                                          height: 300,
                                          color: Colors.grey.shade100,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Iconsax.gallery_slash,
                                                size: 48,
                                                color: AppColor.textSecondary
                                                    .withValues(alpha: 0.5),
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                'Certificate Image Unavailable',
                                                style: TextStyle(
                                                  color: AppColor.textSecondary,
                                                  fontSize: 14.0,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColor.borderLight,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.workspace_premium_outlined,
                                      size: 64,
                                      color: AppColor.info.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Certificate is not generated yet.',
                                      style: AppTypography.titleSmall.copyWith(
                                        color: AppColor.textPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Click regenerate at the top right to generate your certificate.',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.textSecondary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 24),
                            // Verification Status Tag Info
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isVerifiedPeer
                                    ? AppColor.infoLight.withValues(alpha: 0.3)
                                    : AppColor.warningLight.withValues(
                                        alpha: 0.3,
                                      ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isVerifiedPeer
                                        ? Icons.verified
                                        : Icons.info_outline,
                                    color: isVerifiedPeer
                                        ? AppColor.info
                                        : AppColor.warning,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isVerifiedPeer
                                        ? 'Verified Peer'
                                        : 'Pending Verification',
                                    style: TextStyle(
                                      color: isVerifiedPeer
                                          ? AppColor.info
                                          : AppColor.warning,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Actions footer
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    child: Row(
                      children: [
                        Expanded(
                          child: PrimaryPillButton(
                            onPressed: (isDownloadable && !_isProcessing)
                                ? _downloadCertificate
                                : null,
                            label: 'Download',
                            backgroundColor: isDownloadable
                                ? AppColor.primary
                                : AppColor.borderLight,
                            textStyle: AppTypography.titleSmall.copyWith(
                              color: isDownloadable
                                  ? Colors.white
                                  : AppColor.textSecondary.withValues(
                                      alpha: 0.4,
                                    ),
                              fontWeight: FontWeight.bold,
                            ),
                            borderRadius: 16,
                            height: 52,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: PrimaryPillButton(
                            onPressed: (isDownloadable && !_isProcessing)
                                ? _shareCertificate
                                : null,
                            label: 'Share Certificate',
                            backgroundColor: isDownloadable
                                ? AppColor.primary
                                : AppColor.borderLight,
                            textStyle: AppTypography.titleSmall.copyWith(
                              color: isDownloadable
                                  ? Colors.white
                                  : AppColor.textSecondary.withValues(
                                      alpha: 0.4,
                                    ),
                              fontWeight: FontWeight.bold,
                            ),
                            borderRadius: 16,
                            height: 52,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            if (_isProcessing)
              Container(
                color: Colors.black.withValues(alpha: 0.4),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
