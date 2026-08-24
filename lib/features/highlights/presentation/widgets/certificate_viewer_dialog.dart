import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

/// Modal bottom sheet for viewing, downloading, and sharing certificates.
class CertificateViewerDialog extends StatefulWidget {
  final String certificateUrl;
  final String title;
  final String? subtitle;
  final String? certificateNumber;

  const CertificateViewerDialog({
    super.key,
    required this.certificateUrl,
    this.title = 'Official Certificate',
    this.subtitle,
    this.certificateNumber,
  });

  static Future<void> show(
    BuildContext context, {
    required String certificateUrl,
    String title = 'Official Certificate',
    String? subtitle,
    String? certificateNumber,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CertificateViewerDialog(
        certificateUrl: certificateUrl,
        title: title,
        subtitle: subtitle,
        certificateNumber: certificateNumber,
      ),
    );
  }

  @override
  State<CertificateViewerDialog> createState() =>
      _CertificateViewerDialogState();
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
      final uri = Uri.parse(widget.certificateUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          AppSnackBar.showError(context, 'Could not open PDF certificate.');
        }
      }
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final String? path =
          await _downloadCertificateFile(widget.certificateUrl);
      if (path == null) {
        throw Exception('Failed to download certificate file.');
      }

      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('Gallery access permission denied.');
        }
      }

      await Gal.putImage(path);

      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          'Certificate saved to gallery successfully!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to save certificate: $e');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareCertificate() async {
    setState(() => _isProcessing = true);

    try {
      final certNumText = widget.certificateNumber != null &&
              widget.certificateNumber!.isNotEmpty
          ? '\nCertificate No: ${widget.certificateNumber}'
          : '';
      final shareText =
          'Check out my official ${widget.title} from Peers Global!$certNumText\n${widget.certificateUrl}';

      final String? path =
          await _downloadCertificateFile(widget.certificateUrl);
      if (path == null) {
        await SharePlus.instance.share(
          ShareParams(
            text: shareText,
            subject: widget.title,
          ),
        );
        return;
      }

      final XFile xFile = XFile(path);
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: widget.title,
          files: [xFile],
        ),
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to share certificate: $e');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final sheetHeight = mediaQuery.size.height * 0.88;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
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
                Icon(
                  Icons.workspace_premium_rounded,
                  color: const Color(0xFFD4AF37),
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: AppTypography.body.bold
                            .withColor(AppColor.textHeading),
                      ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: AppTypography.caption
                              .withColor(AppColor.textSecondary),
                        ),
                    ],
                  ),
                ),
                if (widget.certificateNumber != null &&
                    widget.certificateNumber!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      widget.certificateNumber!,
                      style: AppTypography.captionSmall.semiBold
                          .withColor(const Color(0xFFB8860B)),
                    ),
                  ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 16),

          // Certificate Preview Body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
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
                              Icon(
                                Icons.picture_as_pdf_rounded,
                                size: 64,
                                color: AppColor.primary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'PDF Certificate Document',
                                style: AppTypography.body.semiBold
                                    .withColor(AppColor.textHeading),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap Open PDF to view full document',
                                style: AppTypography.caption
                                    .withColor(AppColor.textSecondary),
                              ),
                            ],
                          ),
                        )
                      : InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 4.0,
                          child: CachedNetworkImage(
                            imageUrl: widget.certificateUrl,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) {
                              return Image.network(
                                widget.certificateUrl,
                                fit: BoxFit.contain,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },
                                errorBuilder: (context, err, stack) => Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.image_not_supported_outlined,
                                        size: 48,
                                        color: AppColor.textTertiary,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Certificate Preview Unavailable',
                                        style: AppTypography.caption.medium
                                            .withColor(AppColor.textSecondary),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: () async {
                                          final uri = Uri.parse(
                                            widget.certificateUrl,
                                          );
                                          if (await canLaunchUrl(uri)) {
                                            await launchUrl(
                                              uri,
                                              mode: LaunchMode
                                                  .externalApplication,
                                            );
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.open_in_browser,
                                          size: 16,
                                        ),
                                        label: const Text('Open in Browser'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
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
                    icon: Icon(
                      _isPdf
                          ? Icons.open_in_new_rounded
                          : Icons.file_download_outlined,
                      size: 18,
                    ),
                    label: Text(_isPdf ? 'Open PDF' : 'Save to Gallery'),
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
                    icon: const Icon(
                      Icons.share_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: const Text('Share Certificate'),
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
