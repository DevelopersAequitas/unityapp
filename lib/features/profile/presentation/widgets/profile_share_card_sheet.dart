import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/widgets/profile_qr.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/features/profile/presentation/bloc/profile_bloc.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileShareCardSheet extends StatefulWidget {
  final ProfileEntity profile;
  final bool isOwnProfile;

  const ProfileShareCardSheet({
    super.key,
    required this.profile,
    this.isOwnProfile = false,
  });

  static Future<void> show(
    BuildContext context, {
    required ProfileEntity profile,
    bool isOwnProfile = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ProfileShareCardSheet(profile: profile, isOwnProfile: isOwnProfile),
    );
  }

  @override
  State<ProfileShareCardSheet> createState() => _ProfileShareCardSheetState();
}

class _ProfileShareCardSheetState extends State<ProfileShareCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isSharing = false;
  String? _loadedReferralCode;
  String? _loadedReferralLink;

  @override
  void initState() {
    super.initState();
    _fetchReferralInfoIfNeeded();
  }

  Future<void> _fetchReferralInfoIfNeeded() async {
    if (!widget.isOwnProfile) return;
    if (widget.profile.referralCode != null &&
        widget.profile.referralCode!.trim().isNotEmpty) {
      return;
    }
    try {
      final dioClient = context.read<DioClient>();
      final res = await dioClient.dio.get(ApiEndpoints.referralsValidate);
      final raw = res.data['data'];
      final data = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};
      if (mounted && data.isNotEmpty) {
        setState(() {
          _loadedReferralCode = data['referral_code']?.toString();
          _loadedReferralLink = data['referral_link']?.toString();
        });
      }
    } catch (_) {}
  }

  String get _effectiveReferralCode {
    if (_loadedReferralCode != null && _loadedReferralCode!.trim().isNotEmpty) {
      return _loadedReferralCode!.trim();
    }
    final p = widget.profile;
    if (p.referralCode != null && p.referralCode!.trim().isNotEmpty) {
      return p.referralCode!.trim();
    }
    if (widget.isOwnProfile && mounted) {
      final currentProfile = context.read<ProfileBloc>().state.profile;
      if (currentProfile?.referralCode != null &&
          currentProfile!.referralCode!.trim().isNotEmpty) {
        return currentProfile.referralCode!.trim();
      }
    }
    return '';
  }

  String get _shareUrl {
    final code = _effectiveReferralCode;
    if (code.isNotEmpty) {
      return InviteShareHelper.getReferralUrl(code);
    }
    if (widget.isOwnProfile) {
      if (_loadedReferralLink != null &&
          _loadedReferralLink!.trim().isNotEmpty) {
        return _loadedReferralLink!.trim();
      }
      if (widget.profile.referralLink != null &&
          widget.profile.referralLink!.trim().isNotEmpty) {
        return widget.profile.referralLink!.trim();
      }
    }
    return InviteShareHelper.getReferralUrl('', fallbackId: widget.profile.id);
  }

  String? get _effectiveCategory {
    final p = widget.profile;

    final cat =
        (p.isOtherCategory ? p.otherCategoryName : null) ??
        p.businessSubCategory ??
        p.businessCategory ??
        p.mainBusinessCategory ??
        p.otherCategoryName ??
        p.businessType ??
        (p.categories.isNotEmpty
            ? (p.categories.first.level4 ??
                  p.categories.first.level3 ??
                  p.categories.first.level2 ??
                  p.categories.first.level1 ??
                  p.categories.first.circleName)
            : null);

    if (cat != null && cat.trim().isNotEmpty) {
      return cat.trim();
    }
    return null;
  }

  void _onCopyLink() {
    Clipboard.setData(ClipboardData(text: _shareUrl));
    Navigator.pop(context);
    final msg = widget.isOwnProfile
        ? 'Invite referral link copied to clipboard!'
        : 'Profile link copied to clipboard!';
    AppSnackBar.showSuccess(context, msg);
  }

  Future<Uint8List?> _captureCardPngBytes() async {
    try {
      // Allow frame to render and layout cleanly
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(const Duration(milliseconds: 100));

      RenderRepaintBoundary? boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      int attempts = 0;
      while ((boundary == null || boundary.debugNeedsPaint) && attempts < 10) {
        await Future.delayed(const Duration(milliseconds: 80));
        boundary =
            _cardKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        attempts++;
      }

      if (boundary == null || boundary.debugNeedsPaint) {
        debugPrint(
          '[ProfileShareCardSheet] Repaint boundary unavailable or dirty after retries',
        );
        return null;
      }

      ui.Image image;
      try {
        image = await boundary.toImage(pixelRatio: 2.5);
      } catch (e) {
        debugPrint(
          '[ProfileShareCardSheet] Failed to capture at 2.5x ($e), trying 2.0x',
        );
        image = await boundary.toImage(pixelRatio: 2.0);
      }

      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('[ProfileShareCardSheet] Error capturing card image: $e');
      return null;
    }
  }

  Future<void> _onShare() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      final pngBytes = await _captureCardPngBytes();
      if (pngBytes != null && pngBytes.isNotEmpty) {
        final tempDir = await getTemporaryDirectory();
        final cleanId = widget.profile.id.replaceAll(
          RegExp(r'[^a-zA-Z0-9]'),
          '_',
        );
        final fileName =
            'peers_card_${cleanId.isNotEmpty ? cleanId : 'profile'}_${DateTime.now().millisecondsSinceEpoch}.png';
        final filePath = '${tempDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(pngBytes, flush: true);

        if (await file.exists() && await file.length() > 0) {
          if (mounted) {
            setState(() => _isSharing = false);
          }
          await InviteShareHelper.shareInvite(
            code: _effectiveReferralCode,
            referralUrl: _shareUrl,
            displayName: widget.profile.displayName,
            isOwn: widget.isOwnProfile,
            files: [
              XFile(
                filePath,
                mimeType: 'image/png',
                name: 'peers_profile_card.png',
              ),
            ],
          );
          return;
        }
      }

      // Fallback if image capture is completely unavailable
      if (mounted) {
        setState(() => _isSharing = false);
      }
      await InviteShareHelper.shareInvite(
        code: _effectiveReferralCode,
        referralUrl: _shareUrl,
        displayName: widget.profile.displayName,
        isOwn: widget.isOwnProfile,
      );
    } catch (e) {
      debugPrint('[ProfileShareCardSheet] Error sharing card: $e');
      if (mounted) {
        AppSnackBar.showError(context, 'Unable to share profile card: $e');
      }
    } finally {
      if (mounted && _isSharing) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColor.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 10),

              // Modal Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isOwnProfile
                        ? 'Share My Visiting Card'
                        : 'Share Peer Visiting Card',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColor.lightTextPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColor.lightTextSecondary,
                    ),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Card Container with RepaintBoundary for high-res image sharing
              RepaintBoundary(key: _cardKey, child: _buildShareCard(context)),
              const SizedBox(height: 14),

              // Action Buttons: Copy Link + Share Card
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _onCopyLink,
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Copy Link',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColor.lightTextPrimary,
                        side: const BorderSide(color: AppColor.lightBorder),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSharing ? null : _onShare,
                      icon: _isSharing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.share_outlined, size: 15),
                      label: Text(
                        _isSharing ? 'Preparing...' : 'Share Card',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareCard(BuildContext context) {
    final profile = widget.profile;
    final company = profile.companyName ?? '';
    final designation = profile.designation ?? '';
    final workText = [
      if (designation.isNotEmpty) designation,
      if (company.isNotEmpty) company,
    ].join(' • ');
    final cityName =
        profile.city?.name ?? profile.city?.formattedLocation ?? '';
    final stateName = profile.state ?? '';
    final locationText = [
      if (cityName.isNotEmpty) cityName,
      if (stateName.isNotEmpty) stateName,
    ].join(', ');
    final category = _effectiveCategory;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
          BoxShadow(
            color: AppColor.primaryBlue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Luxury Brand Accent Strip
          Container(
            height: 4,
            decoration: const BoxDecoration(gradient: AppColor.brandGradient),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Profile Header: Luxury Avatar + Executive Details
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar with Gradient Ring & Pro Badge
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColor.brandGradient,
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primaryBlue.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        padding: const EdgeInsets.all(1.5),
                        child: AppAvatar(
                          imageUrl: profile.profilePhotoUrl,
                          name: profile.displayName,
                          size: 54,
                          isPro: profile.isPro,
                          showOnlineBadge: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name & Verified Badge
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profile.displayName.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: 0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (profile.isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 15,
                                  color: AppColor.primaryBlue,
                                ),
                              ],
                            ],
                          ),

                          // Designation & Company
                          if (workText.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              workText,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColor.primaryBlue,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],

                          // Category Badge (Visiting Card Specialty Tag)
                          if (category != null && category.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.primaryBlue.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColor.primaryBlue.withValues(
                                    alpha: 0.22,
                                  ),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ShaderMask(
                                    blendMode: BlendMode.srcIn,
                                    shaderCallback: (bounds) => AppColor
                                        .brandGradient
                                        .createShader(bounds),
                                    child: const Icon(
                                      Icons.sell_rounded,
                                      size: 10,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      category,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E293B),
                                        letterSpacing: 0.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Location (City / State / Country)
                          if (locationText.isNotEmpty) ...[
                            const SizedBox(height: 3.5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 11,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    locationText,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xFF64748B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Sleek Divider
                Container(height: 1, color: const Color(0xFFF1F5F9)),

                const SizedBox(height: 12),

                // QR Code Connect Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 0.9,
                    ),
                  ),
                  child: Column(
                    children: [
                      Center(
                        child: ProfileQr(shareUrl: _shareUrl, size: 165),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isOwnProfile
                            ? 'Scan with any camera or QR app to connect'
                            : 'Scan with any camera or QR app to view profile',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // Invite / Referral Code Pill
                if (_effectiveReferralCode.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColor.brandGradientLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColor.primaryBlue.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.qr_code_2_rounded,
                          size: 13,
                          color: AppColor.primaryBlue,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'INVITE CODE: $_effectiveReferralCode',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColor.primaryBlue,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Card Footer Tagline
                const Text(
                  'PEERS GLOBAL BUSINESS NETWORK • CONNECT & GROW',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 0.8,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
