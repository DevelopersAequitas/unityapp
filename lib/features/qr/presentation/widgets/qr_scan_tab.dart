import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/qr/presentation/widgets/qr_scanner_overlay.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class QrScanTab extends StatefulWidget {
  final String userId;
  const QrScanTab({super.key, required this.userId});

  @override
  State<QrScanTab> createState() => _QrScanTabState();
}

class _QrScanTabState extends State<QrScanTab> with WidgetsBindingObserver {
  bool _isScanning = true;
  bool _permissionDenied = false;

  late final MobileScannerController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.status;
    if (mounted) {
      setState(() {
        _permissionDenied = status.isDenied || status.isPermanentlyDenied;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning) return;

    final barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue == null) continue;

      String? scannedId;
      final uri = Uri.tryParse(rawValue);

      if (uri != null) {
        if (uri.scheme == 'peersunity' ||
            uri.scheme == 'fampreneur' ||
            uri.scheme == 'greenpreneur' ||
            uri.scheme == AppEnvironment.appScheme) {
          if (uri.host == 'profile') {
            scannedId = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
          } else if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'profile') {
            scannedId = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
          }
          scannedId ??= uri.queryParameters['profile'] ?? uri.queryParameters['id'];
        } else if (uri.host.contains('peersunity.com') ||
            uri.host.contains('fempreneur.club') ||
            uri.host.contains('greenpreneur.in') ||
            uri.host.contains(AppEnvironment.appDomain)) {
          scannedId = uri.queryParameters['profile'] ?? uri.queryParameters['id'];
          if (scannedId == null || scannedId.isEmpty) {
            if (uri.pathSegments.length >= 2 && uri.pathSegments[0] == 'profile') {
              scannedId = uri.pathSegments[1];
            } else if (uri.pathSegments.isNotEmpty &&
                uri.pathSegments.first != 'profile' &&
                uri.pathSegments.first != 'register') {
              scannedId = uri.pathSegments.first;
            }
          }
        }
      }

      if (scannedId == null) {
        if (rawValue.contains('/profile/')) {
          final parts = rawValue.split('/profile/');
          if (parts.length > 1) {
            scannedId = parts[1].split('?').first;
          }
        } else if (rawValue.contains('profile=')) {
          final parts = rawValue.split('profile=');
          if (parts.length > 1) {
            scannedId = parts[1].split('&').first;
          }
        } else if (rawValue.contains('://profile/')) {
          final parts = rawValue.split('://profile/');
          if (parts.length > 1) {
            scannedId = parts[1].split('?').first;
          }
        } else if (rawValue.startsWith('unitypeers_qr_profile:')) {
          scannedId = rawValue.replaceFirst('unitypeers_qr_profile:', '');
        }
      }

      if (scannedId != null && scannedId.isNotEmpty) {
        scannedId = scannedId.replaceAll('/', '').trim();
        if (scannedId.contains('?')) {
          scannedId = scannedId.split('?').first;
        }

        setState(() {
          _isScanning = false;
        });

        if (scannedId == widget.userId) {
          AppSnackBar.showWarning(context, 'You cannot scan your own QR code');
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

  // ─── Permission Denied UI ───────────────────────────────────────────────────

  Widget _buildPermissionDeniedView() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColor.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Iconsax.camera_slash,
                  size: 48,
                  color: AppColor.error,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Camera Access Required',
                style: AppTypography.h3.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'To scan QR codes and connect with other ${AppEnvironment.product == Product.fampreneur ? 'members' : (AppEnvironment.product == Product.greenpreneur ? 'greenpreneurs' : 'peers')}, please enable camera access in your device settings.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 200,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => openAppSettings(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'OPEN SETTINGS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),
      ),
    );
  }

  // ─── Scanner Error UI ────────────────────────────────────────────────────────

  Widget _buildErrorView(MobileScannerException error) {
    // Treat permission errors the same as a denied state
    final isDenied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    if (isDenied && !_permissionDenied) {
      // Mark as denied so lifecycle observer can retry when user returns
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _permissionDenied = true);
      });
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isDenied ? Iconsax.camera_slash : Iconsax.danger,
              color: AppColor.error,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              isDenied ? 'Camera Access Required' : 'Scanner Error',
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              isDenied
                  ? 'Please enable camera access in Settings to scan QR codes.'
                  : (error.errorDetails?.message ?? error.errorCode.toString()),
              style: AppTypography.bodySmall.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            if (isDenied) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => openAppSettings(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'OPEN SETTINGS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // If we already know permission is denied (from a previous session/check),
    // show the denied UI directly without even mounting MobileScanner.
    if (_permissionDenied) {
      return _buildPermissionDeniedView();
    }

    return Stack(
      children: [
        // MobileScanner handles its own permission request on iOS & Android.
        // It shows a permission dialog the first time, then starts the camera.
        Positioned.fill(
          child: MobileScanner(
            controller: _controller,
            errorBuilder: (context, error) {
              return _buildErrorView(error);
            },
            onDetect: _onDetect,
          ),
        ),
        Positioned.fill(
          child: Container(
            decoration: ShapeDecoration(
              shape: QrScannerOverlayShape(
                borderColor: AppColor.primary,
                borderRadius: 24,
                borderLength: 40,
                borderWidth: 6,
                cutOutSize: 280,
                overlayColor: Colors.black.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 80,
          left: 40,
          right: 40,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Iconsax.scan, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      'ALIGN QR CODE IN FRAME',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.5, end: 0),
            ],
          ),
        ),
      ],
    );
  }
}
