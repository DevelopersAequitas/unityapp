import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:iconsax/iconsax.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/widgets/profile_share_card.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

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

  Future<Uint8List> _generatePdfBytes() async {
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

    final buffer = byteData.buffer.asUint8List();
    final pdf = pw.Document();
    final pdfImage = pw.MemoryImage(buffer);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(image.width.toDouble(), image.height.toDouble()),
        margin: pw.EdgeInsets.zero,
        build: (pw.Context context) {
          return pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain));
        },
      ),
    );

    return await pdf.save();
  }

  Future<void> _savePdf() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final pdfBytes = await _generatePdfBytes();
      final fileName = 'profile_${widget.profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
      
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: pdfBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        AppSnackBar.show(context, message: 'PDF saved successfully!', type: SnackBarType.success);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(context, message: 'Error saving PDF: $e', type: SnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _sharePdf() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final pdfBytes = await _generatePdfBytes();
      final tempDir = await getTemporaryDirectory();
      final fileName = 'profile_${widget.profile.fullName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = await File('${tempDir.path}/$fileName').create();
      await file.writeAsBytes(pdfBytes);

      await SharePlus.instance.share(
        ShareParams(
          text: 'Connect with ${widget.profile.fullName} on Peers Global Unity!',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(context, message: 'Error sharing PDF: $e', type: SnackBarType.error);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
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
                          onPressed: _isProcessing ? null : _savePdf,
                          icon: const Icon(Iconsax.document_download, size: 20),
                          label: const Text('Save PDF'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.primary,
                            side: const BorderSide(color: AppColor.primary, width: 1.5),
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
                          onPressed: _isProcessing ? null : _sharePdf,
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
