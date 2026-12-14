import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/widgets/profile_qr.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_environment.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_state.dart';
import '../../../profile/domain/entities/profile_entity.dart';

class MyQrCodeView extends StatefulWidget {
  const MyQrCodeView({super.key});

  @override
  State<MyQrCodeView> createState() => _MyQrCodeViewState();
}

class _MyQrCodeViewState extends State<MyQrCodeView> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isSharing = false;

  String _resolveReferralCode(ProfileEntity? profile) {
    return InviteShareHelper.resolveReferralCode(profile: profile);
  }

  String _resolveShareUrl(ProfileEntity? profile, String code) {
    return InviteShareHelper.getReferralUrl(code, fallbackId: profile?.id);
  }

  String? _firstNonEmpty(Iterable<String?> values) {
    for (final value in values) {
      if (value != null) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty && trimmed.toLowerCase() != 'null') {
          return trimmed;
        }
      }
    }
    return null;
  }

  String? _effectiveCategory(ProfileEntity? p) {
    if (p == null) return null;

    final activeCircleId = p.activeCircle?.id;
    ProfileCategoryEntity? activeCat;
    if (activeCircleId != null && activeCircleId.isNotEmpty) {
      for (final c in p.categories) {
        if (c.circleId == activeCircleId) {
          activeCat = c;
          break;
        }
      }
    }

    return _firstNonEmpty([
      if (p.isOtherCategory) p.otherCategoryName,
      p.businessSubCategory,
      p.otherCategoryName,
      activeCat?.level4,
      ...p.categories.map((c) => c.level4),
      p.businessCategory,
      p.mainBusinessCategory,
      p.businessType,
      activeCat?.level3,
      activeCat?.level2,
      activeCat?.level1,
      ...p.categories.map((c) => c.level3),
      ...p.categories.map((c) => c.level2),
      ...p.categories.map((c) => c.level1),
      activeCat?.circleName,
      ...p.categories.map((c) => c.circleName),
    ]);
  }

  void _copyCode(String code) {
    if (code.isEmpty) return;
    Clipboard.setData(ClipboardData(text: code));
    AppSnackBar.showSuccess(context, 'Invite code copied: $code');
  }

  void _copyLink(String link) {
    Clipboard.setData(ClipboardData(text: link));
    AppSnackBar.showSuccess(context, 'Invite link copied to clipboard!');
  }

  Future<Uint8List?> _captureCardPngBytes() async {
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      if (boundary.debugNeedsPaint) {
        await WidgetsBinding.instance.endOfFrame;
      }

      ui.Image image;
      try {
        image = await boundary.toImage(pixelRatio: 3.0);
      } catch (e) {
        image = await boundary.toImage(pixelRatio: 2.0);
      }

      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('[MyQrCodeView] Error capturing QR card image: $e');
      return null;
    }
  }

  Future<void> _shareCard(
    ProfileEntity? profile,
    String code,
    String shareUrl,
  ) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      File? shareFile;

      // 1. Try capturing on-screen rendered card
      final pngBytes = await _captureCardPngBytes();
      if (pngBytes != null && pngBytes.isNotEmpty) {
        final tempDir = await getTemporaryDirectory();
        final cleanId = (profile?.id ?? 'me').replaceAll(
          RegExp(r'[^a-zA-Z0-9]'),
          '_',
        );
        final fileName =
            'peers_qr_${cleanId.isNotEmpty ? cleanId : 'me'}_${DateTime.now().millisecondsSinceEpoch}.png';
        final filePath = '${tempDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(pngBytes, flush: true);
        if (await file.exists() && await file.length() > 0) {
          shareFile = file;
        }
      }

      // 2. Guaranteed fallback: Generate crisp QR card file directly
      shareFile ??= await InviteShareHelper.generateQrCardFile(
        code: code,
        referralUrl: shareUrl,
        displayName: profile?.displayName,
      );

      final files = (shareFile != null && await shareFile.exists())
          ? [
              XFile(
                shareFile.path,
                mimeType: 'image/png',
                name: 'peers_qr_card.png',
              ),
            ]
          : null;

      if (mounted) {
        setState(() => _isSharing = false);
      }

      await InviteShareHelper.shareInvite(
        code: code,
        referralUrl: shareUrl,
        displayName: profile?.displayName,
        isOwn: true,
        files: files,
      );
    } catch (e) {
      debugPrint('[MyQrCodeView] Error sharing QR card: $e');
      if (mounted) {
        AppSnackBar.showError(context, 'Unable to share QR card: $e');
      }
    } finally {
      if (mounted && _isSharing) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        final profile = state.profile;
        final code = _resolveReferralCode(profile);
        final shareUrl = _resolveShareUrl(profile, code);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              RepaintBoundary(
                key: _cardKey,
                child: _buildProfileQrCard(profile, code, shareUrl),
              ),
              const SizedBox(height: 14),
              _buildActions(profile, code, shareUrl),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileQrCard(
    ProfileEntity? profile,
    String code,
    String shareUrl,
  ) {
    final rawName = profile?.displayName;
    final name = (rawName != null && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'Peers Member';
    final company = profile?.companyName?.trim() ?? '';
    final designation = profile?.designation?.trim() ?? '';
    final workText = [
      if (designation.isNotEmpty) designation,
      if (company.isNotEmpty) company,
    ].join(' • ');

    final cityName =
        _firstNonEmpty([
          profile?.city?.name,
          profile?.city?.formattedLocation,
          profile?.businessCity,
        ]) ??
        '';
    final stateName = profile?.state?.trim() ?? '';
    final locationText = [
      if (cityName.isNotEmpty) cityName,
      if (stateName.isNotEmpty &&
          !cityName.toLowerCase().contains(stateName.toLowerCase()))
        stateName,
    ].join(', ');
    final category = _effectiveCategory(profile);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDCE7F5), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // User Profile Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFEFF6FF),
                    width: 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: AppAvatar(
                  imageUrl: profile?.profilePhotoUrl,
                  name: name,
                  size: 50,
                  isPro: profile?.isPro ?? false,
                  showOnlineBadge: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                              letterSpacing: 0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: Color(0xFF2563EB),
                        ),
                      ],
                    ),
                    if (workText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        workText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (category != null && category.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.sell_outlined,
                            size: 12,
                            color: Color(0xFFE11D48),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              category,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFE11D48),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (locationText.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              locationText,
                              style: const TextStyle(
                                fontSize: 11.5,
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
          Container(
            height: 1,
            color: const Color(0xFFE2E8F0).withValues(alpha: 0.60),
          ),
          const SizedBox(height: 14),

          // Keep the QR on a plain, high-contrast white surface.
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
            ),
            padding: const EdgeInsets.all(14),
            child: ProfileQr(shareUrl: shareUrl),
          ),

          const SizedBox(height: 12),
          Text(
            AppEnvironment.appName.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2563EB),
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Scan with any camera or Peers app to connect',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
          if (code.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF93C5FD).withValues(alpha: 0.70),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 15,
                    color: Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'INVITE CODE: $code',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActions(ProfileEntity? profile, String code, String shareUrl) {
    return Row(
      children: [
        // Share the card with a simple brand-blue button.
        Expanded(
          flex: 13,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1D4ED8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isSharing
                    ? null
                    : () => _shareCard(profile, code, shareUrl),
                borderRadius: BorderRadius.circular(14),
                child: Center(
                  child: _isSharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.upload_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Share Card',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Link and Code use the same simple outlined style.
        Expanded(
          flex: 10,
          child: _buildQrActionButton(
            onTap: () => _copyLink(shareUrl),
            icon: Icons.link_rounded,
            label: 'Link',
          ),
        ),

        if (code.isNotEmpty) ...[
          const SizedBox(width: 8),
          Expanded(
            flex: 10,
            child: _buildQrActionButton(
              onTap: () => _copyCode(code),
              icon: Icons.copy_rounded,
              label: 'Code',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQrActionButton({
    required VoidCallback onTap,
    required IconData icon,
    required String label,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE7F5)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: const Color(0xFF1D4ED8)),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
