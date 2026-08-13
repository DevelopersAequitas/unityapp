import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

/// Modal bottom sheet or dialog for viewing, downloading, and sharing certificates.
class CertificateViewerDialog extends StatefulWidget {
  final String certificateUrl;
  final String title;
  final String? subtitle;

  const CertificateViewerDialog({
    super.key,
    required this.certificateUrl,
    this.title = 'Official Certificate',
    this.subtitle,
  });

  static Future<void> show(
    BuildContext context, {
    required String certificateUrl,
    String title = 'Official Certificate',
    String? subtitle,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CertificateViewerDialog(
        certificateUrl: certificateUrl,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<CertificateViewerDialog> createState() => _CertificateViewerDialogState();
}

class _CertificateViewerDialogState extends State<CertificateViewerDialog> {
  bool _isProcessing = false;

  bool get _isPdf => widget.certificateUrl.toLowerCase().contains('.pdf');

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
    if (_isPdf) {
      // Launch PDF in browser or external viewer
      final uri = Uri.parse(widget.certificateUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          AppSnackBar.show(context, message: 'Could not open PDF certificate.', type: SnackBarType.error);
        }
      }
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final String? path = await _downloadCertificateFile(widget.certificateUrl);
      if (path == null) {
        throw Exception('Failed to download certificate file.');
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
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareCertificate() async {
    setState(() => _isProcessing = true);

    try {
      final String? path = await _downloadCertificateFile(widget.certificateUrl);
      if (path == null) {
        // Fallback to sharing text link if file download fails
        await Share.share(
          'Check out my official ${widget.title} from Peers Global:\n${widget.certificateUrl}',
          subject: widget.title,
        );
        return;
      }

      final XFile xFile = XFile(path);
      await Share.shareXFiles(
        [xFile],
        text: 'Check out my official ${widget.title} from Peers Global!',
        subject: widget.title,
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
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.borderLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.workspace_premium_rounded, color: AppColor.primary, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: AppTypography.body.bold.withColor(AppColor.textHeading),
                      ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: AppTypography.caption.withColor(AppColor.textSecondary),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: AppColor.textSecondary),
                ),
              ],
            ),
          ),

          const Divider(height: 20),

          // Certificate Preview Body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColor.backgroundLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColor.borderLight),
                  ),
                  child: _isPdf
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.picture_as_pdf_rounded, size: 64, color: AppColor.primary),
                              const SizedBox(height: 16),
                              Text(
                                'PDF Certificate Document',
                                style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap download/open to view full PDF document',
                                style: AppTypography.caption.withColor(AppColor.textSecondary),
                              ),
                            ],
                          ),
                        )
                      : InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 4.0,
                          child: CachedNetworkImage(
                            imageUrl: widget.certificateUrl,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Iconsax.gallery_slash, size: 48, color: AppColor.textTertiary),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Certificate Preview Unavailable',
                                    style: AppTypography.caption.medium.withColor(AppColor.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            fit: BoxFit.contain,
                          ),
                        ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isProcessing ? null : _downloadCertificate,
                    icon: Icon(_isPdf ? Icons.open_in_new_rounded : Iconsax.document_download, size: 18),
                    label: Text(_isPdf ? 'Open PDF' : 'Save Image'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColor.primary,
                      side: BorderSide(color: AppColor.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _shareCertificate,
                    icon: const Icon(Iconsax.share, size: 18, color: Colors.white),
                    label: const Text('Share'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
