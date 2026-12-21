import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// Turns the card shown on screen into a picture that can be shared. It
/// captures what the member sees, so the picture always matches the card.
class CardImageController {
  final GlobalKey _key = GlobalKey();

  /// Space around the card in the picture, and the picture's background.
  static const double padding = 32;

  /// Saves the card as a PNG in the temporary folder and returns its path, or
  /// null if it could not be drawn. Sharing then falls back to text alone.
  Future<String?> saveToFile() async {
    try {
      final boundary =
          _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final card = await boundary.toImage(pixelRatio: 3);
      final png = await _compose(card);
      card.dispose();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/business_card_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(png);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  /// The card on a white sheet with a soft shadow, so it looks right in any
  /// chat app, light or dark.
  Future<List<int>> _compose(ui.Image card) async {
    const pad = padding * 3;
    final width = card.width + pad * 2;
    final height = card.height + pad * 2;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final rect = Rect.fromLTWH(
      pad,
      pad,
      card.width.toDouble(),
      card.height.toDouble(),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.shift(const Offset(0, 24)),
        const Radius.circular(42),
      ),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36),
    );
    canvas.drawImage(card, Offset(pad, pad), Paint());
    final sheet = await recorder.endRecording().toImage(
      width.round(),
      height.round(),
    );
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    sheet.dispose();
    return bytes!.buffer.asUint8List();
  }
}

/// Marks the card the controller captures.
class CardImageBoundary extends StatelessWidget {
  final CardImageController controller;
  final Widget child;

  const CardImageBoundary({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: controller._key, child: child);
}
