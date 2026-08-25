// tool/create_icon_fampreneur.dart
// Run with: dart run tool/create_icon_fampreneur.dart
//
// ignore_for_file: avoid_print
// Creates TWO icon images for Fampreneur flavor:
//
// 1. assets/fempreneur_foreground.png (1024x1024)
//    - Full logo centered at 840px
//
// 2. assets/fempreneur_adaptive_foreground.png (1024x1024)
//    - Full logo centered at 600px (Android safe zone)

import 'dart:io';
import 'package:image/image.dart' as img;

img.Image buildIconCanvas({
  required img.Image src,
  required int canvasSize,
  required int logoMax,
}) {
  // Scale logo to fit within logoMax x logoMax keeping aspect ratio
  final scale = logoMax / (src.width > src.height ? src.width : src.height);
  final newW = (src.width * scale).round();
  final newH = (src.height * scale).round();
  final scaled = img.copyResize(src,
      width: newW, height: newH, interpolation: img.Interpolation.cubic);

  // White canvas
  final canvas = img.Image(width: canvasSize, height: canvasSize);
  img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 255));

  // Center logo
  final offsetX = (canvasSize - newW) ~/ 2;
  final offsetY = (canvasSize - newH) ~/ 2;
  img.compositeImage(canvas, scaled, dstX: offsetX, dstY: offsetY);

  print('  Logo: ${newW}x$newH, offset: x=$offsetX y=$offsetY');
  return canvas;
}

void main() {
  const srcPath = 'assets/fempreneur_logo.png';
  const canvasSize = 1024;

  final srcFile = File(srcPath);
  if (!srcFile.existsSync()) {
    print('ERROR: Source not found at $srcPath');
    exit(1);
  }

  final src = img.decodePng(srcFile.readAsBytesSync())!;
  print('Loaded source: ${src.width}x${src.height}');

  // ── 1. Regular icon (iOS + legacy Android) ──────────────────────────────
  print('\n[1] Building fempreneur_foreground.png (iOS / legacy Android)...');
  final regular = buildIconCanvas(src: src, canvasSize: canvasSize, logoMax: 840);
  File('assets/fempreneur_foreground.png').writeAsBytesSync(img.encodePng(regular));
  print('✅ Saved: assets/fempreneur_foreground.png');

  // ── 2. Adaptive icon foreground (Android API 26+) ─────────────────────
  print('\n[2] Building fempreneur_adaptive_foreground.png (Android adaptive)...');
  final adaptive = buildIconCanvas(src: src, canvasSize: canvasSize, logoMax: 600);
  File('assets/fempreneur_adaptive_foreground.png').writeAsBytesSync(img.encodePng(adaptive));
  print('✅ Saved: assets/fempreneur_adaptive_foreground.png');

  print('\nDone preparing icons!');
}
