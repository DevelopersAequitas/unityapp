// tool/create_icon.dart
// Run with: dart run tool/create_icon.dart
//
// Creates TWO icon images:
//
// 1. assets/foreground.png  (1024x1024)
//    - Full logo at 840px — used for iOS and legacy Android (no safe-zone crop)
//
// 2. assets/adaptive_foreground.png  (1024x1024)
//    - Full logo at 600px — used for Android adaptive icons (API 26+)
//    - Android adaptive icons crop the outer 16.67% (18dp of 108dp) from each side
//    - Safe zone = inner 66.67% = 683px of 1024px
//    - Logo at 600px sits well within that safe zone → nothing gets cut off

import 'dart:io';
import 'package:flutter/material.dart';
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

  debugPrint('  Logo: ${newW}x$newH, offset: x=$offsetX y=$offsetY');
  return canvas;
}

void main() {
  const srcPath = 'assets/Peers Global Unity Logo.png';
  const canvasSize = 1024;

  final srcFile = File(srcPath);
  if (!srcFile.existsSync()) {
    debugPrint('ERROR: Source not found at $srcPath');
    exit(1);
  }

  final src = img.decodePng(srcFile.readAsBytesSync())!;
  debugPrint('Loaded source: ${src.width}x${src.height}');

  // ── 1. Regular icon (iOS + legacy Android) ──────────────────────────────
  // Full logo at 840px — fills ~82% of canvas, no auto-crop applied
  debugPrint('\n[1] Building foreground.png (iOS / legacy Android)...');
  final regular = buildIconCanvas(src: src, canvasSize: canvasSize, logoMax: 840);
  File('assets/foreground.png').writeAsBytesSync(img.encodePng(regular));
  debugPrint('✅ Saved: assets/foreground.png');

  // ── 2. Adaptive icon foreground (Android API 26+) ─────────────────────
  // Android adaptive icons crop outer 16.67% on each side (safe zone = 66.67%)
  // 1024 × 0.667 = 683px safe zone → logo at 600px fits comfortably inside
  debugPrint('\n[2] Building adaptive_foreground.png (Android adaptive)...');
  final adaptive = buildIconCanvas(src: src, canvasSize: canvasSize, logoMax: 600);
  File('assets/adaptive_foreground.png').writeAsBytesSync(img.encodePng(adaptive));
  debugPrint('✅ Saved: assets/adaptive_foreground.png');

  debugPrint('\nDone! Now run: dart run flutter_launcher_icons');
}
