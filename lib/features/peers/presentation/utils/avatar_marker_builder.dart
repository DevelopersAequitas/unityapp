import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/widgets/app_avatar.dart';

/// Builds round profile-photo map pins (photo, or gradient initials when
/// there is no photo) with a pointer at the bottom. Results are cached per
/// key so each avatar is only downloaded and drawn once.
class AvatarMarkerBuilder {
  AvatarMarkerBuilder._();

  static final Map<String, BitmapDescriptor> _cache = {};
  static final Map<String, Future<BitmapDescriptor>> _inFlight = {};

  // Logical (dp) sizes.
  static const double _peerAvatar = 44;
  static const double _userAvatar = 52;
  static const double _ring = 3;
  static const double _border = 2;
  static const double _pointer = 9;
  static const double _labelHeight = 16;

  static const Color _peerRing = Color(0xFF2563EB);
  static const List<Color> _userRing = [Color(0xFF2563EB), Color(0xFFE11D48)];

  static BitmapDescriptor? cached(String key) => _cache[key];

  static String cacheKey({
    required String id,
    String? imageUrl,
    bool isCurrentUser = false,
  }) =>
      '${isCurrentUser ? 'me' : 'peer'}|$id|${imageUrl ?? ''}';

  static Future<BitmapDescriptor> build({
    required String key,
    required String name,
    String? imageUrl,
    bool isCurrentUser = false,
    double devicePixelRatio = 3,
  }) {
    final hit = _cache[key];
    if (hit != null) return Future.value(hit);
    return _inFlight[key] ??= _draw(
      name: name,
      imageUrl: imageUrl,
      isCurrentUser: isCurrentUser,
      dpr: devicePixelRatio,
    ).then((descriptor) {
      _cache[key] = descriptor;
      return descriptor;
    }).whenComplete(() {
      // Block body on purpose: returning the removed Future here would make
      // whenComplete wait on itself and never complete.
      _inFlight.remove(key);
    });
  }

  static bool _hasValidUrl(String? url) =>
      url != null &&
      url.trim().isNotEmpty &&
      url.trim() != 'null' &&
      !url.contains('peersuser.png');

  static Future<ui.Image?> _loadImage(String url, int sizePx) async {
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: sizePx,
        targetHeight: sizePx,
      );
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }

  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();
    return parts.isEmpty ? 'P' : parts;
  }

  static Future<BitmapDescriptor> _draw({
    required String name,
    required String? imageUrl,
    required bool isCurrentUser,
    required double dpr,
  }) async {
    final avatar = isCurrentUser ? _userAvatar : _peerAvatar;
    final outer = avatar + (_ring + _border) * 2;
    // The pointer tip is the bottom edge of the bitmap, so with a
    // (0.5, 1.0) anchor the tip sits exactly on the coordinate.
    final width = outer;
    final height = outer + _pointer;

    final photo = _hasValidUrl(imageUrl)
        ? await _loadImage(imageUrl!.trim(), (avatar * dpr).round())
        : null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(dpr);

    final center = Offset(width / 2, outer / 2);
    final ringRect = Rect.fromCircle(center: center, radius: outer / 2);

    // Ring paint: brand gradient for "you", solid blue for peers.
    final ringPaint = Paint()..isAntiAlias = true;
    if (isCurrentUser) {
      ringPaint.shader = const LinearGradient(colors: _userRing)
          .createShader(ringRect);
    } else {
      ringPaint.color = _peerRing;
    }

    // Soft shadow.
    canvas.drawCircle(
      center.translate(0, 1.5),
      outer / 2,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Pointer triangle below the ring.
    final tipY = outer + _pointer;
    final pointer = Path()
      ..moveTo(center.dx - 7, outer - 3)
      ..lineTo(center.dx + 7, outer - 3)
      ..lineTo(center.dx, tipY)
      ..close();
    canvas.drawPath(pointer, ringPaint);

    // Ring, white border, then avatar.
    canvas.drawCircle(center, outer / 2, ringPaint);
    canvas.drawCircle(
      center,
      avatar / 2 + _border,
      Paint()..color = Colors.white,
    );

    final avatarRect = Rect.fromCircle(center: center, radius: avatar / 2);
    canvas.save();
    canvas.clipPath(Path()..addOval(avatarRect));
    if (photo != null) {
      paintImage(
        canvas: canvas,
        rect: avatarRect,
        image: photo,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      );
    } else {
      canvas.drawRect(
        avatarRect,
        Paint()
          ..shader = AppAvatar.getGradientForName(name).createShader(avatarRect),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: _initials(name),
          style: TextStyle(
            color: Colors.white,
            fontSize: avatar * 0.38,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        center - Offset(tp.width / 2, tp.height / 2),
      );
    }
    canvas.restore();

    // "YOU" pill over the bottom of the ring for the current user.
    if (isCurrentUser) {
      final tp = TextPainter(
        text: const TextSpan(
          text: 'YOU',
          style: TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pillW = math.max(tp.width + 12, 30.0);
      final pillRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, outer - 2),
          width: pillW,
          height: _labelHeight,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        pillRect.inflate(1.5),
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..shader = const LinearGradient(colors: _userRing)
              .createShader(pillRect.outerRect),
      );
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, pillRect.center.dy - tp.height / 2),
      );
    }

    final image = await recorder
        .endRecording()
        .toImage((width * dpr).ceil(), (height * dpr).ceil());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      png!.buffer.asUint8List(),
      width: width,
      height: height,
    );
  }
}
