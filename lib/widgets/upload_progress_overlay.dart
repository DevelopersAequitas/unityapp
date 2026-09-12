import 'dart:math';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Data class representing current file upload progress.
class UploadProgress {
  final int sentBytes;
  final int totalBytes;
  final double percentage; // 0.0 to 100.0
  final String statusText;

  const UploadProgress({
    this.sentBytes = 0,
    this.totalBytes = 0,
    this.percentage = 0.0,
    this.statusText = 'Uploading...',
  });

  String get formattedSent => formatBytes(sentBytes);
  String get formattedTotal => formatBytes(totalBytes);
  String get formattedProgress => '${percentage.clamp(0.0, 100.0).toStringAsFixed(1)}%';

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    final i = (log(bytes) / log(1024)).floor().clamp(0, suffixes.length - 1);
    final value = bytes / pow(1024, i);
    return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${suffixes[i]}';
  }

  UploadProgress copyWith({
    int? sentBytes,
    int? totalBytes,
    double? percentage,
    String? statusText,
  }) {
    return UploadProgress(
      sentBytes: sentBytes ?? this.sentBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      percentage: percentage ?? this.percentage,
      statusText: statusText ?? this.statusText,
    );
  }
}

/// Helper controller for throttling progress updates to prevent UI stutter/lag.
class UploadProgressNotifier extends ValueNotifier<UploadProgress?> {
  UploadProgressNotifier([super.value]);

  int _lastUpdateTimestamp = 0;
  double _lastDispatchedPercentage = -1.0;

  void start({String statusText = 'Preparing upload...'}) {
    _lastUpdateTimestamp = DateTime.now().millisecondsSinceEpoch;
    _lastDispatchedPercentage = 0.0;
    value = UploadProgress(
      sentBytes: 0,
      totalBytes: 0,
      percentage: 0.0,
      statusText: statusText,
    );
  }

  void updateProgress(int sent, int total, {String? statusText}) {
    if (total <= 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final percentage = (sent / total * 100.0).clamp(0.0, 100.0);

    // Throttle updates: dispatch if >= 0.5% change OR >= 75ms elapsed OR complete
    final isComplete = sent >= total;
    final significantDelta = (percentage - _lastDispatchedPercentage).abs() >= 0.5;
    final timeElapsed = (now - _lastUpdateTimestamp) >= 75;

    if (isComplete || significantDelta || timeElapsed) {
      _lastUpdateTimestamp = now;
      _lastDispatchedPercentage = percentage;
      
      final currentStatus = isComplete
          ? 'Processing on server...'
          : (statusText ?? (percentage >= 99.0 ? 'Finalizing upload...' : 'Uploading media...'));

      value = UploadProgress(
        sentBytes: sent,
        totalBytes: total,
        percentage: percentage,
        statusText: currentStatus,
      );
    }
  }

  void finish() {
    value = null;
    _lastDispatchedPercentage = -1.0;
  }
}

/// A modern, glassmorphic progress card rendered over image or video previews.
class UploadProgressPreviewCard extends StatelessWidget {
  final UploadProgress progress;
  final VoidCallback? onCancel;

  const UploadProgressPreviewCard({
    super.key,
    required this.progress,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final percentFraction = (progress.percentage / 100.0).clamp(0.0, 1.0);
    final isProcessing = progress.percentage >= 100.0 || progress.sentBytes >= progress.totalBytes && progress.totalBytes > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with subtle glow
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.primary.withValues(alpha: 0.2),
                  border: Border.all(
                    color: AppColor.primary.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: isProcessing
                      ? SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(AppColor.primaryLight),
                          ),
                        )
                      : Icon(
                          Icons.cloud_upload_rounded,
                          color: AppColor.primaryLight,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // Title and status
              Text(
                isProcessing ? 'Processing on Server...' : 'Uploading Media',
                style: AppTypography.titleSmall.bold.copyWith(
                  color: Colors.white,
                  fontSize: 16,
                  letterSpacing: 0.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),

              // Detailed byte counts (e.g. 172.2 MB / 178.9 MB)
              if (progress.totalBytes > 0)
                Text(
                  '${progress.formattedSent} of ${progress.formattedTotal} (${progress.formattedProgress})',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                )
              else
                Text(
                  progress.statusText,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),

              // Animated linear progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  children: [
                    Container(
                      height: 8,
                      width: double.infinity,
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: isProcessing ? 1.0 : percentFraction,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColor.primaryLight,
                              AppColor.primary,
                              const Color(0xFF00C853),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Percentage display badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isProcessing ? 'Finalizing...' : 'Please keep app open',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      progress.formattedProgress,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
}

/// Standalone Full-screen / Modal Upload Progress Dialog
class UploadProgressDialog extends StatelessWidget {
  final ValueNotifier<UploadProgress?> progressNotifier;
  final String title;

  const UploadProgressDialog({
    super.key,
    required this.progressNotifier,
    this.title = 'Uploading Video',
  });

  static Future<void> show(
    BuildContext context, {
    required ValueNotifier<UploadProgress?> progressNotifier,
    String title = 'Uploading Video',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (ctx) => PopScope(
        canPop: false,
        child: UploadProgressDialog(
          progressNotifier: progressNotifier,
          title: title,
        ),
      ),
    );
  }

  static void hide(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ValueListenableBuilder<UploadProgress?>(
        valueListenable: progressNotifier,
        builder: (context, progress, _) {
          final p = progress ?? const UploadProgress();
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2430),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.cloud_upload_rounded,
                        color: AppColor.primaryLight,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTypography.bodyMedium.bold.copyWith(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.statusText,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColor.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        p.formattedProgress,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (p.percentage / 100.0).clamp(0.0, 1.0),
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColor.primaryLight),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      p.totalBytes > 0
                          ? '${p.formattedSent} / ${p.formattedTotal}'
                          : 'Processing...',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Please wait',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
