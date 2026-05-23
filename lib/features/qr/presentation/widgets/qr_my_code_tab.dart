import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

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
    setState(() {
      _isSharing = true;
    });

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
      final file = await File('${tempDir.path}/peers_qr_code.png').create();
      await file.writeAsBytes(buffer);

      final shareUrl = 'https://peersunity.com/profile?=${widget.userId}';
      final appUrl = 'peersunity://profile/${widget.userId}';

      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            'Connect with me on Peers Global Unity! Scan my QR code or click here: $shareUrl\n\n(Already have the app? Tap: $appUrl)',
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to share QR code: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String qrData = 'https://peersunity.com/?profile=${widget.userId}';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColor.primary.withValues(alpha: 0.05), Colors.white],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RepaintBoundary(
                  key: _qrKey,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 40,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.05),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          // decoration: BoxDecoration(
                          //   shape: BoxShape.circle,
                          //   border: Border.all(
                          //     color: AppColor.primary.withValues(alpha: 0.2),
                          //     width: 2,
                          //   ),
                          // ),
                          child: widget.userAvatar != null
                              ? CircleAvatar(
                                  radius: 45,
                                  backgroundImage:
                                      widget.userAvatar!.startsWith('http')
                                      ? NetworkImage(widget.userAvatar!)
                                      : AssetImage(widget.userAvatar!)
                                            as ImageProvider,
                                )
                              : CircleAvatar(
                                  radius: 45,
                                  backgroundColor: AppColor.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  child: const Icon(
                                    Iconsax.user,
                                    size: 40,
                                    color: AppColor.primary,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          widget.userName,
                          style: AppTypography.h3.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w900,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'UNITY MEMBER',
                            style: AppTypography.caption.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.grey.shade100,
                              width: 1,
                            ),
                          ),
                          child: QrImageView(
                            data: qrData,
                            version: QrVersions.auto,
                            size: 180.0,
                            backgroundColor: Colors.white,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppColor.primary,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(
                  begin: const Offset(0.9, 0.9),
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: 32),
            if (widget.referralCode != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColor.primary.withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Iconsax.gift,
                          color: AppColor.primary,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Invite Peers',
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Grow your community by inviting other entrepreneurs to collaborate.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Share.share(
                            "Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.\n\nIt's World's first AI-powered Community of Collaboration.\nJoin me inside. Use my personal invite link:\nhttps://peersunity.com/register?ref=${widget.referralCode}\nSee you there",
                          );
                        },
                        icon: const Icon(Iconsax.export, size: 20),
                        label: const Text(
                          'SHARE INVITE LINK',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColor.primary,
                          side: const BorderSide(color: AppColor.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),
              const SizedBox(height: 32),
            ],
            SizedBox(
              width: double.infinity,
              height: 56,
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
                    : const Icon(Iconsax.share, color: Colors.white),
                label: Text(
                  _isSharing ? 'PREPARING...' : 'SHARE QR PROFILE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  elevation: 4,
                  shadowColor: AppColor.primary.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.2, end: 0),
            const SizedBox(height: 32),
            Text(
              'Share your profile QR code with others to connect instantly within the Unity network.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
                height: 1.5,
              ),
            ).animate().fadeIn(delay: 600.ms),
          ],
        ),
      ),
    );
  }
}
