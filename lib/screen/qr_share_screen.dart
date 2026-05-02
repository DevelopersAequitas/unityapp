import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/screen/member_profile_screen.dart';

import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_animate/flutter_animate.dart';

class QrShareScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String? userAvatar;

  const QrShareScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.userAvatar,
  });

  @override
  State<QrShareScreen> createState() => _QrShareScreenState();
}

class _QrShareScreenState extends State<QrShareScreen> with SingleTickerProviderStateMixin {
  final GlobalKey _qrKey = GlobalKey();
  bool _isSharing = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _shareQrCode() async {
    if (_isSharing) return;
    setState(() {
      _isSharing = true;
    });

    try {
      // Small delay to ensure rendering is complete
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to share QR code: $e')));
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
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SharedAppBar(
        titleText: 'QR Profile',
        canShowBack: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColor.buttonbackgroundcolor,
          unselectedLabelColor: AppColor.textSecondary,
          indicatorColor: AppColor.buttonbackgroundcolor,
          tabs: const [
            Tab(text: 'My QR Code', icon: Icon(Icons.qr_code)),
            Tab(text: 'Scan QR', icon: Icon(Icons.qr_code_scanner)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyQrCodeTab(),
          _ScannerTabWidget(userId: widget.userId),
        ],
      ),
    );
  }

  Widget _buildMyQrCodeTab() {
    final String qrData = 'https://peersunity.com/?profile=${widget.userId}';

    return Container(
          color: AppColor.primary.withValues(alpha: 0.2),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RepaintBoundary(
                key: _qrKey,
                child: Container(
                  padding: const EdgeInsets.only(
                    left: 60,
                    right: 60,
                    top: 40,
                    bottom: 40,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.userAvatar != null &&
                          widget.userAvatar!.startsWith('http'))
                        CircleAvatar(
                          radius: 40,
                          backgroundImage: NetworkImage(widget.userAvatar!),
                          backgroundColor: Colors.grey[200],
                        )
                      else if (widget.userAvatar != null &&
                          widget.userAvatar!.startsWith('assets/'))
                        CircleAvatar(
                          radius: 40,
                          backgroundImage: AssetImage(widget.userAvatar!),
                          backgroundColor: Colors.grey[200],
                        )
                      else
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: AppColor.buttonbackgroundcolor
                              .withValues(alpha: 0.1),
                          child: const Icon(
                            Icons.person,
                            size: 40,
                            color: AppColor.buttonbackgroundcolor,
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        widget.userName,
                        style: AppTypography.headingMedium.withColor(
                          AppColor.textHeading,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan to connect',
                        style: AppTypography.body.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 180.0,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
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
                      : const Icon(Icons.share, color: Colors.white),
                  label: Text(
                    _isSharing ? 'Preparing Share...' : 'Share QR Code',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ).animate().fade(delay: 200.ms, duration: 400.ms),
              const SizedBox(height: 24),
              Text(
                'Ask another member to scan this QR code\nto instantly view your profile.',
                textAlign: TextAlign.center,
                style: AppTypography.body.withColor(AppColor.textSecondary),
              ).animate().fade(delay: 300.ms, duration: 500.ms),
            ],
          ),
        )
        .animate()
        .fade(duration: 400.ms)
        .scale(begin: const Offset(0.9, 0.9), curve: Curves.easeOutBack);
  }
}

class _ScannerTabWidget extends StatefulWidget {
  final String userId;
  const _ScannerTabWidget({required this.userId});

  @override
  State<_ScannerTabWidget> createState() => _ScannerTabWidgetState();
}

class _ScannerTabWidgetState extends State<_ScannerTabWidget> {
  bool _isScanning = true;
  bool _hasPermission = false;
  bool _permissionDenied = false;
  final MobileScannerController _controller = MobileScannerController();

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    if (mounted) {
      setState(() {
        _hasPermission = status.isGranted;
        _permissionDenied = status.isPermanentlyDenied || status.isDenied;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue == null) continue;

      String? scannedId;
      final uri = Uri.tryParse(rawValue);

      if (uri != null) {
        if (uri.scheme == 'peersunity') {
          if (uri.host == 'profile') {
            scannedId = uri.pathSegments.isNotEmpty
                ? uri.pathSegments.first
                : null;
          } else if (uri.pathSegments.isNotEmpty &&
              uri.pathSegments.first == 'profile') {
            scannedId = uri.pathSegments.length > 1
                ? uri.pathSegments[1]
                : null;
          }
          scannedId ??=
              uri.queryParameters['profile'] ?? uri.queryParameters['id'];
        } else if (uri.host.contains('peersunity.com')) {
          scannedId =
              uri.queryParameters['profile'] ?? uri.queryParameters['id'];
          if (scannedId == null || scannedId.isEmpty) {
            if (uri.pathSegments.length >= 2 &&
                uri.pathSegments[0] == 'profile') {
              scannedId = uri.pathSegments[1];
            } else if (uri.pathSegments.isNotEmpty &&
                uri.pathSegments.first != 'profile' &&
                uri.pathSegments.first != 'register') {
              scannedId = uri.pathSegments.first;
            }
          }
        }
      }

      // Legacy/String-based fallback if Uri parsing didn't find anything
      if (scannedId == null) {
        if (rawValue.startsWith('https://peersunity.com/profile/')) {
          scannedId = rawValue.replaceFirst(
            'https://peersunity.com/profile/',
            '',
          );
        } else if (rawValue.contains('profile=')) {
          final parts = rawValue.split('profile=');
          if (parts.length > 1) {
            scannedId = parts[1].split('&').first;
          }
        } else if (rawValue.startsWith('peersunity://profile/')) {
          scannedId = rawValue.replaceFirst('peersunity://profile/', '');
        } else if (rawValue.startsWith('unitypeers_qr_profile:')) {
          scannedId = rawValue.replaceFirst('unitypeers_qr_profile:', '');
        }
      }

      if (scannedId != null && scannedId.isNotEmpty) {
        // Sanitize
        scannedId = scannedId.replaceAll('/', '').trim();
        if (scannedId.contains('?')) {
          scannedId = scannedId.split('?').first;
        }

        setState(() {
          _isScanning = false;
        });

        if (scannedId == widget.userId) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You cannot scan your own QR code')),
          );
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              setState(() {
                _isScanning = true;
              });
            }
          });
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MemberProfileScreen(memberId: scannedId!),
          ),
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionDenied) {
      return Container(
        color: AppColor.primary.withValues(alpha: 0.2),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt,
                size: 64,
                color: AppColor.textSecondary,
              ),
              const SizedBox(height: 16),
              Text(
                'Camera permission is required\nto scan QR codes.',
                textAlign: TextAlign.center,
                style: AppTypography.body.withColor(AppColor.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => openAppSettings(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                ),
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasPermission) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        Positioned.fill(
          child: MobileScanner(
            controller: _controller,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 64,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Scanner Error',
                        style: AppTypography.headingMedium.withColor(
                          Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${error.errorDetails?.message ?? error.errorCode}',
                        style: AppTypography.body.withColor(Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'If you just added the package, completely STOP and REBUILD the app.',
                        style: AppTypography.bodySmall.withColor(Colors.yellow),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
            onDetect: _onDetect,
          ),
        ),
        // Overlay for scanner
        Positioned.fill(
          child: Container(
            decoration: ShapeDecoration(
              shape: const QrScannerOverlayShape(
                borderColor: AppColor.buttonbackgroundcolor,
                borderRadius: 12,
                borderLength: 30,
                borderWidth: 8,
                cutOutSize: 250,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 60,
          left: 0,
          right: 0,
          child: Column(
            children: [
              Text(
                'Align QR code within the frame',
                style: AppTypography.headingMedium.withColor(Colors.white),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 3.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
  });

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(10.0);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return getLeftTopPath(rect)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final mBorderLength = borderLength > cutOutSize / 2 + borderOffset
        ? cutOutSize / 2 + borderOffset
        : borderLength;
    final mCutOutSize = cutOutSize;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final boxPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.dstOut;

    final cutOutRect = Rect.fromLTWH(
      rect.left + width / 2 - mCutOutSize / 2,
      rect.top + height / 2 - mCutOutSize / 2,
      mCutOutSize,
      mCutOutSize,
    );

    canvas
      ..saveLayer(rect, backgroundPaint)
      ..drawRect(rect, backgroundPaint)
      // Draw top right corner
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          cutOutRect.right - mBorderLength,
          cutOutRect.top,
          cutOutRect.right,
          cutOutRect.top + mBorderLength,
          topRight: Radius.circular(borderRadius),
        ),
        borderPaint,
      )
      // Draw top left corner
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          cutOutRect.left,
          cutOutRect.top,
          cutOutRect.left + mBorderLength,
          cutOutRect.top + mBorderLength,
          topLeft: Radius.circular(borderRadius),
        ),
        borderPaint,
      )
      // Draw bottom right corner
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          cutOutRect.right - mBorderLength,
          cutOutRect.bottom - mBorderLength,
          cutOutRect.right,
          cutOutRect.bottom,
          bottomRight: Radius.circular(borderRadius),
        ),
        borderPaint,
      )
      // Draw bottom left corner
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          cutOutRect.left,
          cutOutRect.bottom - mBorderLength,
          cutOutRect.left + mBorderLength,
          cutOutRect.bottom,
          bottomLeft: Radius.circular(borderRadius),
        ),
        borderPaint,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius)),
        boxPaint,
      )
      ..restore();
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
    );
  }
}
