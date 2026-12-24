import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Cuts a captured photo down to what was inside the card frame on screen, so
/// the card fills the picture and only that part is read and sent.
class CardPhotoCropper {
  const CardPhotoCropper._();

  /// A little extra around the frame, so a card edge is never cut off.
  static const double margin = 0.04;

  /// The part of the photo, as fractions from 0 to 1, that was inside [frame].
  ///
  /// The live picture fills the [pane] without being stretched, so some of it
  /// can be off screen. [preview] is its upright size and [photo] the photo's
  /// size. If the photo has a different shape from the live picture, the
  /// centre of the photo is the part that was on screen.
  static Rect fractions({
    required Rect frame,
    required Size pane,
    required Size preview,
    required Size photo,
  }) {
    final scale = math.max(
      pane.width / preview.width,
      pane.height / preview.height,
    );
    final shown = Size(preview.width * scale, preview.height * scale);
    final dx = (pane.width - shown.width) / 2;
    final dy = (pane.height - shown.height) / 2;
    // The frame as fractions of the live picture.
    var l = (frame.left - dx) / shown.width;
    var t = (frame.top - dy) / shown.height;
    var r = (frame.right - dx) / shown.width;
    var b = (frame.bottom - dy) / shown.height;

    final previewShape = preview.width / preview.height;
    final photoShape = photo.width / photo.height;
    if ((photoShape - previewShape).abs() > 0.01) {
      if (photoShape > previewShape) {
        // The photo is wider: only a middle band of it was on screen.
        final k = previewShape / photoShape;
        l = (1 - k) / 2 + l * k;
        r = (1 - k) / 2 + r * k;
      } else {
        final k = photoShape / previewShape;
        t = (1 - k) / 2 + t * k;
        b = (1 - k) / 2 + b * k;
      }
    }
    return Rect.fromLTRB(
      (l - margin).clamp(0.0, 1.0),
      (t - margin).clamp(0.0, 1.0),
      (r + margin).clamp(0.0, 1.0),
      (b + margin).clamp(0.0, 1.0),
    );
  }

  /// Writes a cropped copy of [path] and returns its path. If the photo
  /// cannot be read, the original path is returned so nothing is lost.
  static Future<String> crop(
    String path, {
    required Rect frame,
    required Size pane,
    required Size preview,
  }) async {
    try {
      final job = _Job(path, frame, pane, preview);
      // Flutter's native decoder applies EXIF orientation during decoding.
      // Keep the original decoder as a fallback for unsupported images.
      final pixels = await _decodePhoto(path);
      return await compute(_cropFile, (job, pixels));
    } catch (_) {
      return path;
    }
  }
}

class _Job {
  final String path;
  final Rect frame;
  final Size pane;
  final Size preview;

  const _Job(this.path, this.frame, this.pane, this.preview);
}

typedef _Pixels = ({int width, int height, ByteData data});

Future<_Pixels?> _decodePhoto(String path) async {
  Codec? codec;
  Image? image;
  try {
    codec = await instantiateImageCodec(await File(path).readAsBytes());
    image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ImageByteFormat.rawRgba);
    if (data == null) return null;
    return (width: image.width, height: image.height, data: data);
  } catch (_) {
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}

/// Keep cropping and JPEG encoding off the UI thread.
Future<String> _cropFile((_Job, _Pixels?) input) async {
  final (job, pixels) = input;
  final img.Image photo;
  if (pixels == null) {
    final decoded = img.decodeImage(await File(job.path).readAsBytes());
    if (decoded == null) return job.path;
    photo = img.bakeOrientation(decoded);
  } else {
    photo = img.Image.fromBytes(
      width: pixels.width,
      height: pixels.height,
      bytes: pixels.data.buffer,
      bytesOffset: pixels.data.offsetInBytes,
      numChannels: 4,
    );
  }
  final f = CardPhotoCropper.fractions(
    frame: job.frame,
    pane: job.pane,
    preview: job.preview,
    photo: Size(photo.width.toDouble(), photo.height.toDouble()),
  );
  final x = (f.left * photo.width).round();
  final y = (f.top * photo.height).round();
  final w = (f.width * photo.width).round().clamp(1, photo.width - x);
  final h = (f.height * photo.height).round().clamp(1, photo.height - y);
  var card = img.copyCrop(photo, x: x, y: y, width: w, height: h);
  // A card photo does not need to be larger than this to be read.
  if (card.width > 1280) card = img.copyResize(card, width: 1280);
  final out = '${job.path}.card.jpg';
  await File(out).writeAsBytes(img.encodeJpg(card, quality: 85));
  return out;
}
