import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/core/constants/app_environment.dart';

class FullScreenImageViewer extends StatefulWidget {
  final String imageUrl;
  final String? heroTag;
  final bool isNetworkImage;
  final bool showShareAndSave;
  final String? title;
  final String? customShareText;
  final String? shareUrl;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    this.heroTag,
    this.isNetworkImage = true,
    this.showShareAndSave = false,
    this.title,
    this.customShareText,
    this.shareUrl,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  bool _isSaving = false;
  bool _isSharing = false;

  Future<String?> _downloadImage(String url) async {
    try {
      if (!widget.isNetworkImage) {
        final byteData = await DefaultAssetBundle.of(context).load(url);
        final bytes = byteData.buffer.asUint8List();
        final tempDir = await getTemporaryDirectory();
        final fileName = 'Creative_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsBytes(bytes);
        return file.path;
      }

      // Use DefaultCacheManager to get the file robustly, which handles HTTP client
      // closed connection exceptions and caches perfectly.
      final file = await DefaultCacheManager().getSingleFile(url);
      return file.path;
    } catch (e) {
      debugPrint('Error downloading/loading image: $e');
    }
    return null;
  }

  Future<void> _handleSave() async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSaving = true);

    try {
      final String? path = await _downloadImage(widget.imageUrl);
      if (path == null) {
        throw Exception('Failed to download image.');
      }

      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('Gallery access denied.');
        }
      }

      await Gal.putImage(path);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Creative saved to gallery successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error saving creative: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleShare() async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSharing = true);

    try {
      final String? path = await _downloadImage(widget.imageUrl);
      if (path == null) {
        throw Exception('Failed to download image.');
      }

      if (!mounted) return;

      final String websiteLink = widget.shareUrl ?? 'https://${AppEnvironment.appDomain}';
      final String hashtag = AppEnvironment.product == Product.fampreneur
          ? '#Fempreneur'
          : (AppEnvironment.product == Product.greenpreneur ? '#Greenpreneur' : '#PeersGlobal');

      final String textToShare;
      if (widget.customShareText != null && widget.customShareText!.trim().isNotEmpty) {
        textToShare = widget.customShareText!;
      } else {
        final String badgeTitle = (widget.title != null && widget.title!.trim().isNotEmpty)
            ? widget.title!.trim()
            : 'Recognition';
        textToShare = 'Honored to share my "$badgeTitle" Recognition Badge on ${AppEnvironment.appName}! 🌟\n\n'
            '"Peers are Partners in Business and Friends in Life."\n\n'
            'Connect with us: $websiteLink\n\n'
            '$hashtag #CommunityOfCollaboration #PeerCollaboration';
      }

      await SharePlus.instance.share(
        ShareParams(
          text: textToShare,
          files: [XFile(path)],
        ),
      );
    } catch (e) {
      debugPrint('Error sharing creative: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to share creative'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full screen image with zoom - tap anywhere to close
          GestureDetector(
            onTap: () {
              if (!_isSaving && !_isSharing) {
                Navigator.of(context).pop();
              }
            },
            child: SizedBox.expand(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Center(
                  child: Hero(
                    tag: widget.heroTag ?? widget.imageUrl,
                    child: widget.isNetworkImage
                        ? CachedNetworkImage(
                            imageUrl: widget.imageUrl,
                            fit: BoxFit.contain,
                            errorWidget: (context, url, error) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                      size: 64,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Failed to load image',
                                      style: AppTypography.body.withColor(
                                        Colors.white.withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          )
                        : Image.asset(
                            widget.imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                      size: 64,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Failed to load image',
                                      style: AppTypography.body.withColor(
                                        Colors.white.withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
          // Close button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back button
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    onPressed: () {
                      if (!_isSaving && !_isSharing) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  // Close button
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    onPressed: () {
                      if (!_isSaving && !_isSharing) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          // Floating Action Bar for Share and Save
          if (widget.showShareAndSave)
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Share Button
                      Expanded(
                        child: TextButton.icon(
                          onPressed: (_isSaving || _isSharing) ? null : _handleShare,
                          icon: _isSharing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(
                                  Icons.share_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                          label: Text(
                            _isSharing ? 'Sharing...' : 'Share',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Inter',
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      // Divider
                      Container(
                        width: 1.5,
                        height: 24,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      // Save to Gallery Button
                      Expanded(
                        child: TextButton.icon(
                          onPressed: (_isSaving || _isSharing) ? null : _handleSave,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(
                                  Icons.download_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                          label: Text(
                            _isSaving ? 'Saving...' : 'Save to Gallery',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Inter',
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
