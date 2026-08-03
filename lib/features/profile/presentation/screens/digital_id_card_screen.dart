import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/core/constants/app_environment.dart';

class DigitalIdCardScreen extends StatefulWidget {
  final ProfileEntity profile;
  final int connectionsCount;
  final int? p2pMeetings;
  final int? businessDeals;
  final int? testimonials;

  const DigitalIdCardScreen({
    super.key,
    required this.profile,
    required this.connectionsCount,
    this.p2pMeetings,
    this.businessDeals,
    this.testimonials,
  });

  @override
  State<DigitalIdCardScreen> createState() => _DigitalIdCardScreenState();
}

class _DigitalIdCardScreenState extends State<DigitalIdCardScreen> {
  final GlobalKey _shareKey = GlobalKey();
  bool _isProcessing = false;

  Future<Uint8List> _generateImageBytes() async {
    // Small delay to ensure render object is ready
    await Future.delayed(const Duration(milliseconds: 300));
    final boundary = _shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('Could not find share card boundary');
    }

    final image = await boundary.toImage(pixelRatio: 3.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw Exception('Could not generate image data');
    }

    return byteData.buffer.asUint8List();
  }

  Future<void> _saveImage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final imageBytes = await _generateImageBytes();
      final fileName = 'profile_${widget.profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
      
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: imageBytes,
        fileExtension: 'png',
        mimeType: MimeType.png,
      );

      if (mounted) {
        AppSnackBar.show(context, message: 'Image saved successfully!', type: SnackBarType.success);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(context, message: 'Error saving image: $e', type: SnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareImage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final imageBytes = await _generateImageBytes();
      final tempDir = await getTemporaryDirectory();
      final fileName = 'profile_${widget.profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = await File('${tempDir.path}/$fileName').create();
      await file.writeAsBytes(imageBytes);

      final shareLink = 'https://${AppEnvironment.appDomain}/share?type=profile&id=${widget.profile.id}';
      final displayName = widget.profile.fullName.trim().toLowerCase().startsWith('peer ')
          ? widget.profile.fullName.trim()
          : 'Peer ${widget.profile.fullName.trim()}';
      
      await SharePlus.instance.share(
        ShareParams(
          text: 'Connect with $displayName on Peers Global Unity!\n\n$shareLink',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(context, message: 'Error sharing card: $e', type: SnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'DIGITAL CARD',
          isTransparent: true,
          useRoundedCorners: false,
          leading: IconButton(
            icon: const Icon(Iconsax.arrow_left_2),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: RepaintBoundary(
                        key: _shareKey,
                        child: ProfileShareCard(
                          profile: widget.profile,
                          connectionsOverride: widget.connectionsCount,
                          isSimplified: true,
                          p2pMeetings: widget.p2pMeetings,
                          businessDeals: widget.businessDeals,
                          testimonials: widget.testimonials,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isProcessing ? null : _saveImage,
                          icon: const Icon(Iconsax.image, size: 20),
                          label: const Text('Save Image'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.primary,
                            side: BorderSide(color: AppColor.primary, width: 1.5),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: PrimaryPillButton(
                          onPressed: _isProcessing ? null : _shareImage,
                          label: 'Share Card',
                          backgroundColor: AppColor.primary,
                          textStyle: AppTypography.titleSmall.copyWith(
                            color: Colors.white,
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
