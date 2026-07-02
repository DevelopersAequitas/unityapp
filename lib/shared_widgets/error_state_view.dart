import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unity/features/support/presentation/screens/submit_ticket_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ErrorStateView extends StatefulWidget {
  final String errorMessage;
  final VoidCallback onRetry;
  final String screenName;

  const ErrorStateView({
    super.key,
    required this.errorMessage,
    required this.onRetry,
    required this.screenName,
  });

  @override
  State<ErrorStateView> createState() => _ErrorStateViewState();
}

class _ErrorStateViewState extends State<ErrorStateView> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _isCapturing = false;

  String get _friendlyMessage {
    final msg = widget.errorMessage.toLowerCase();
    if (msg.contains('404')) {
      return 'The requested page or item was not found.';
    }
    if (msg.contains('500') || msg.contains('502') || msg.contains('503')) {
      return 'Server error. We are experiencing issues on our end. Please try again shortly.';
    }
    if (msg.contains('connection') ||
        msg.contains('socketexception') ||
        msg.contains('network') ||
        msg.contains('failed host lookup') ||
        msg.contains('timeout')) {
      return 'Network connection issue. Please check your internet connection and try again.';
    }
    return 'An unexpected error occurred. Please try again.';
  }

  String get _cleanedDetails {
    var raw = widget.errorMessage.trim();
    final parts = raw.split(':');
    final cleanParts = <String>[];
    for (var part in parts) {
      final p = part.trim();
      final lower = p.toLowerCase();
      if (lower == 'exception' ||
          lower == 'error' ||
          lower == 'httpexception' ||
          lower.isEmpty ||
          RegExp(r'^\d+$').hasMatch(lower)) {
        continue;
      }
      cleanParts.add(p);
    }

    if (cleanParts.isEmpty) {
      return '';
    }

    final uniqueParts = <String>[];
    for (var p in cleanParts) {
      if (uniqueParts.isEmpty || uniqueParts.last.toLowerCase() != p.toLowerCase()) {
        uniqueParts.add(p);
      }
    }

    final result = uniqueParts.join(': ');
    if (result.isEmpty) return '';
    return result[0].toUpperCase() + result.substring(1);
  }

  Future<void> _handleSupport(BuildContext context) async {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Help & Support'),
          content: const Text(
            'Would you like to raise a support ticket with a screenshot of this error to help us diagnose the issue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _navigateToSupport(context, withScreenshot: false);
              },
              child: const Text('Without Screenshot'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _navigateToSupport(context, withScreenshot: true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('With Screenshot'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _navigateToSupport(BuildContext context, {required bool withScreenshot}) async {
    String? screenshotPath;
    if (withScreenshot) {
      setState(() {
        _isCapturing = true;
      });
      // Allow UI to rebuild without dialog before capturing
      await Future.delayed(const Duration(milliseconds: 100));
      try {
        final RenderRepaintBoundary? boundary =
            _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
          final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final Uint8List pngBytes = byteData.buffer.asUint8List();
            final directory = await getTemporaryDirectory();
            final path = '${directory.path}/screenshot_${DateTime.now().millisecondsSinceEpoch}.png';
            final file = File(path);
            await file.writeAsBytes(pngBytes);
            screenshotPath = path;
          }
        }
      } catch (e) {
        debugPrint('Error capturing screenshot: $e');
      } finally {
        if (mounted) {
          setState(() {
            _isCapturing = false;
          });
        }
      }
    }

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubmitTicketScreen(
          initialSubject: 'Error in ${widget.screenName}',
          initialDescription: 'An error occurred in ${widget.screenName}:\n\n${widget.errorMessage}',
          preSelectedScreenshotPath: screenshotPath,
          screenName: widget.screenName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: _boundaryKey,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent,
                size: 64,
              ),
              Text(
                _friendlyMessage,
                style: AppTypography.title.copyWith(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              if (_cleanedDetails.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _cleanedDetails,
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w400,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: widget.onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: const Color(0xFFF1F5F9),
                      foregroundColor: const Color(0xFF475569),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isCapturing ? null : () => _handleSupport(context),
                    icon: _isCapturing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.support_agent_rounded, size: 18),
                    label: const Text('Help & Support'),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
}
