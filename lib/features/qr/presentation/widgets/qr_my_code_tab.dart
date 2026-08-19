import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/core/constants/app_environment.dart';

class QrMyCodeTab extends StatefulWidget {
  final String userId;
  final String userName;
  final String? userAvatar;
  final String? referralCode;

  const QrMyCodeTab({
    super.key,
    required this.userId,
    required this.userName,
    this.userAvatar,
    this.referralCode,
  });

  @override
  State<QrMyCodeTab> createState() => _QrMyCodeTabState();
}

class _QrMyCodeTabState extends State<QrMyCodeTab> {
  final GlobalKey _qrKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareQrCode() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      await Future.delayed(const Duration(milliseconds: 100));

      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not find QR code boundary');

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not generate image data');

      final buffer = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final String prefix = AppEnvironment.product == Product.fampreneur
          ? 'fempreneur'
          : (AppEnvironment.product == Product.greenpreneur
                ? 'greenpreneur'
                : 'peers');
      final file = await File('${tempDir.path}/${prefix}_qr_code.png').create();
      await file.writeAsBytes(buffer);

      final shareUrl =
          'https://${AppEnvironment.appDomain}/share?type=profile&id=${widget.userId}';
      final appTitle = AppEnvironment.product == Product.fampreneur
          ? 'Fempreneur Unity'
          : (AppEnvironment.product == Product.greenpreneur
                ? 'Greenpreneur Unity'
                : 'Peers Global Unity');

      await SharePlus.instance.share(
        ShareParams(
          text:
              'Connect with me on $appTitle! Scan my QR code or click here: $shareUrl',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to share QR code: $e');
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String qrData =
        'https://${AppEnvironment.appDomain}/?profile=${widget.userId}';
    final resolvedAvatarUrl = MediaUrlUtils.resolveMediaUrl(widget.userAvatar);
    final String appTitle = AppEnvironment.product == Product.fampreneur
        ? 'Fempreneur Unity'
        : (AppEnvironment.product == Product.greenpreneur
              ? 'Greenpreneur Unity'
              : 'Peers Global Unity');
    String initials = '?';
    if (widget.userName.trim().isNotEmpty) {
      final parts = widget.userName.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        initials = (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
      } else {
        initials = parts[0][0].toUpperCase();
      }
    }

    return Container(
      color: const Color(0xFFF5F7FA),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 36.0),
        child: Column(
          children: [
            // ── QR Card ───────────────────────────────────────
            RepaintBoundary(
              key: _qrKey,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App logo + name header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          appTitle,
                          style: AppTypography.caption.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // User avatar
                    Container(
                      width: 86,
                      height: 86,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColor.primary.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: resolvedAvatarUrl.isNotEmpty
                            ? (() {
                                final bool isNetwork = resolvedAvatarUrl
                                    .startsWith('http');
                                final bool isAsset = resolvedAvatarUrl
                                    .startsWith('assets/');
                                if (isNetwork) {
                                  return Image.network(
                                    resolvedAvatarUrl,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                              color: AppColor.primary,
                                              alignment: Alignment.center,
                                              child: Text(
                                                initials,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 32,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                  );
                                } else if (isAsset) {
                                  return Image.asset(
                                    resolvedAvatarUrl,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                              color: AppColor.primary,
                                              alignment: Alignment.center,
                                              child: Text(
                                                initials,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 32,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                  );
                                } else {
                                  return Container(
                                    color: AppColor.primary,
                                    alignment: Alignment.center,
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }
                              })()
                            : Container(
                                color: AppColor.primary,
                                alignment: Alignment.center,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // User name
                    Text(
                      widget.userName,
                      style: AppTypography.h3.copyWith(
                        color: AppColor.textHeading,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 6),

                    // Member badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'UNITY PEER',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 10,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── QR code with logo overlaid at center ───
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey.shade100,
                          width: 1.5,
                        ),
                      ),
                      child: SizedBox(
                        width: 190,
                        height: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // 1. QR code in the background
                            QrImageView(
                              data: qrData,
                              version: QrVersions.auto,
                              size: 190.0,
                              backgroundColor: Colors.white,
                              errorCorrectionLevel: QrErrorCorrectLevel
                                  .H, // Higher to support center overlay
                              eyeStyle: QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: AppColor.primary,
                              ),
                              dataModuleStyle: QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.circle,
                                color: AppColor.primary,
                              ),
                            ),

                            // 2. Center logo: profile pic or initials overlay (flat white border, radius 12, no shadow)
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.all(2.5),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: resolvedAvatarUrl.isNotEmpty
                                    ? (() {
                                        final bool isNetwork = resolvedAvatarUrl
                                            .startsWith('http');
                                        final bool isAsset = resolvedAvatarUrl
                                            .startsWith('assets/');
                                        if (isNetwork) {
                                          return Image.network(
                                            resolvedAvatarUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    Container(
                                                      color: AppColor.primary,
                                                      alignment:
                                                          Alignment.center,
                                                      child: Text(
                                                        initials,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                          );
                                        } else if (isAsset) {
                                          return Image.asset(
                                            resolvedAvatarUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) =>
                                                    Container(
                                                      color: AppColor.primary,
                                                      alignment:
                                                          Alignment.center,
                                                      child: Text(
                                                        initials,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                          );
                                        } else {
                                          return Container(
                                            color: AppColor.primary,
                                            alignment: Alignment.center,
                                            child: Text(
                                              initials,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          );
                                        }
                                      })()
                                    : Container(
                                        color: AppColor.primary,
                                        alignment: Alignment.center,
                                        child: Text(
                                          initials,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Footer hint
                    Text(
                      AppEnvironment.appDomain,
                      style: AppTypography.caption.copyWith(
                        color: AppColor.textTertiary,
                        letterSpacing: 0.4,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Scan hint
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.scan, size: 14, color: AppColor.textSecondary),
                const SizedBox(width: 6),
                Text(
                  'Point any camera to scan & connect',
                  style: AppTypography.caption.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ── Referral card ─────────────────────────────────
            if (widget.referralCode != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColor.primary.withValues(alpha: 0.1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Iconsax.gift,
                            color: AppColor.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          AppEnvironment.product == Product.fampreneur
                              ? 'Invite Members'
                              : (AppEnvironment.product == Product.greenpreneur
                                    ? 'Invite Greenpreneurs'
                                    : 'Invite Peers'),
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Grow your community by inviting other entrepreneurs to collaborate.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final communityName =
                              AppEnvironment.product == Product.fampreneur
                              ? 'Fempreneur'
                              : (AppEnvironment.product == Product.greenpreneur
                                    ? 'Greenpreneur'
                                    : 'Peers Global');
                          SharePlus.instance.share(
                            ShareParams(
                              text:
                                  "Just joined $communityName - A powerful community where entrepreneurs grow together through collaboration.\n\nIt's World's first AI-powered Community of Collaboration.\nJoin me inside. Use my personal invite link:\nhttps://${AppEnvironment.appDomain}/register?ref=${widget.referralCode}\nSee you there",
                            ),
                          );
                        },
                        icon: const Icon(Iconsax.export, size: 18),
                        label: const Text(
                          'SHARE INVITE LINK',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColor.primary,
                          side: BorderSide(color: AppColor.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ── Share QR button ───────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _isSharing ? null : _shareQrCode,
                icon: _isSharing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Iconsax.share, color: Colors.white, size: 20),
                label: Text(
                  _isSharing ? 'PREPARING...' : 'SHARE QR PROFILE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  elevation: 2,
                  shadowColor: AppColor.primary.withValues(alpha: 0.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
