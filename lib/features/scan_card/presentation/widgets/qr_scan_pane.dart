import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import 'card_viewfinder.dart';
import 'qr_scan_controls.dart';

/// QR mode of Smart Connect. It does what the Peers QR scanner does: a member
/// QR or a card QR is handed to the same router, so the connection flow and
/// its checks are unchanged.
class QrScanPane extends StatefulWidget {
  const QrScanPane({super.key});

  @override
  State<QrScanPane> createState() => _QrScanPaneState();
}

class _QrScanPaneState extends State<QrScanPane> {
  late final MobileScannerController _controller;
  bool _processing = false;
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _torchOn.dispose();
    super.dispose();
  }

  Future<void> _handle(String raw) async {
    if (_processing || raw.trim().isEmpty) return;
    _processing = true;
    HapticFeedback.mediumImpact();
    try {
      await _controller.stop();
      if (!mounted) return;
      await DeepLinkService.instance.handleScannedContent(raw.trim(), context);
    } finally {
      if (mounted) {
        // Wait a moment so the same code is not read twice.
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        if (mounted) {
          await _controller.start();
          _processing = false;
        }
      }
    }
  }

  Future<void> _fromGallery() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    BarcodeCapture? result;
    try {
      result = await _controller.analyzeImage(file.path);
    } catch (_) {
      result = null;
    }
    final raw = result?.barcodes.firstOrNull?.rawValue;
    if (!mounted) return;
    if (raw == null || raw.trim().isEmpty) {
      AppSnackBar.showError(context, 'No QR code found in that picture');
      return;
    }
    await _handle(raw);
  }

  static const double _controls = 120;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return ColoredBox(
      color: p.background,
      child: LayoutBuilder(
        builder: (context, c) {
          // A square frame, with the camera only inside it. The rest of the
          // screen is plain, and the controls sit under the frame.
          final frame = CardViewfinder.frameFor(
            Size(c.maxWidth, c.maxHeight),
            topInset: 8,
            bottomInset: _controls,
            shape: 1,
            widthFactor: 0.72,
            maxWidth: 300,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(
                clipper: CardFrameClipper(frame),
                child: MobileScanner(
                  controller: _controller,
                  onDetect: (c) =>
                      _handle(c.barcodes.firstOrNull?.rawValue ?? ''),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'The camera is not available. Allow camera access in '
                        'Settings to scan.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const CardViewfinder(
                topInset: 8,
                bottomInset: _controls,
                shape: 1,
                widthFactor: 0.72,
                maxWidth: 300,
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: QrScanControls(
                  torchOn: _torchOn,
                  onTorch: () async {
                    await _controller.toggleTorch();
                    _torchOn.value = !_torchOn.value;
                  },
                  onGallery: _fromGallery,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
