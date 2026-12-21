import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

enum CardCameraStart { started, denied, unavailable }

/// The phone camera, as the card scanner needs it. It is an interface so the
/// scanner's behaviour can be tested without a camera.
abstract class CardCamera {
  Future<CardCameraStart> start();

  /// The live picture. Only valid after [start] returned `started`.
  Widget preview();

  /// The size of the live picture upright, so it can fill the screen without
  /// being stretched.
  Size get previewSize;

  Future<void> setTorch(bool on);

  /// Takes a photo and returns the file's path.
  Future<String> takePicture();

  /// Frees the camera so other apps and screens can use it.
  Future<void> dispose();
}

/// The device camera through the `camera` plugin.
class DeviceCardCamera implements CardCamera {
  CameraController? _controller;

  /// The phone has one camera for the whole app. A screen that is closing
  /// frees it a moment after the next screen asks for it, which makes the
  /// second start fail. Every start waits for the camera to be freed first,
  /// and a start that fails is tried again once or twice.
  static Future<void> _freeing = Future.value();

  static const List<String> _deniedCodes = [
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
    'CameraAccessRestricted',
  ];

  @override
  Future<CardCameraStart> start() async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      await _freeing;
      try {
        final cameras = await availableCameras();
        if (cameras.isEmpty) return CardCameraStart.unavailable;
        final back = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        final controller = CameraController(
          back,
          ResolutionPreset.high,
          enableAudio: false,
        );
        _controller = controller;
        await controller.initialize();
        try {
          await controller.setFlashMode(FlashMode.off);
        } catch (_) {
          // A camera without a flash still works.
        }
        return CardCameraStart.started;
      } on CameraException catch (e) {
        debugPrint(
          '[CardCamera] start $attempt failed: ${e.code} ${e.description}',
        );
        await dispose();
        if (_deniedCodes.contains(e.code)) return CardCameraStart.denied;
      } catch (e) {
        debugPrint('[CardCamera] start $attempt failed: $e');
        await dispose();
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    return CardCameraStart.unavailable;
  }

  @override
  Widget preview() => CameraPreview(_controller!);

  @override
  Size get previewSize {
    final s = _controller?.value.previewSize;
    // The sensor reports landscape; the phone is held upright.
    return s == null ? const Size(3, 4) : Size(s.height, s.width);
  }

  @override
  Future<void> setTorch(bool on) async {
    await _controller?.setFlashMode(on ? FlashMode.torch : FlashMode.off);
  }

  @override
  Future<String> takePicture() async => (await _controller!.takePicture()).path;

  @override
  Future<void> dispose() {
    final c = _controller;
    _controller = null;
    if (c == null) return _freeing;
    // The next start waits for this to finish.
    return _freeing = _freeing.then((_) async {
      try {
        await c.dispose();
      } catch (_) {}
    });
  }
}
