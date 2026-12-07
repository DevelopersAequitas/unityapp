import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/app_environment.dart';
import '../../features/profile/domain/entities/profile_entity.dart';

/// Centralized helper for referral links, invite messages, and profile card sharing.
///
/// All invite codes and peer/user share cards share the same canonical URL format:
/// `https://peersglobal.com/app/register?ref=<REFERRAL_CODE>`
///
/// Peers Global tagline:
/// "World's first community of collaborations"
///
/// Modifying the message here updates the text across the entire app.
class InviteShareHelper {
  InviteShareHelper._();

  /// Canonical base URL for registration referrals.
  static String get registrationBaseUrl =>
      '${AppEnvironment.deepLinkBaseUrl}/register';

  /// Peers Global brand tagline.
  static const String brandTagline =
      "World's first community of collaborations";

  /// Generates the canonical referral URL.
  ///
  /// Example:
  /// https://peersglobal.com/app/register?ref=CHIRA13046
  static String getReferralUrl(String? referralCode, {String? fallbackId}) {
    final code = (referralCode != null && referralCode.trim().isNotEmpty)
        ? referralCode.trim()
        : (fallbackId?.trim() ?? '');

    if (code.isNotEmpty) {
      return '$registrationBaseUrl?ref=$code';
    }

    return registrationBaseUrl;
  }

  /// Resolves the referral code from available entities and fallback fields.
  static String resolveReferralCode({
    String? referralCode,
    ProfileEntity? profile,
  }) {
    if (referralCode != null && referralCode.trim().isNotEmpty) {
      final clean = referralCode.trim();
      _cachedCurrentRefCode = clean;
      return clean;
    }

    if (profile?.referralCode != null &&
        profile!.referralCode!.trim().isNotEmpty) {
      final clean = profile.referralCode!.trim();
      _cachedCurrentRefCode = clean;
      return clean;
    }

    return _cachedCurrentRefCode ?? '';
  }

  static String? _cachedCurrentRefCode;

  /// Globally cache current user's referral code for share footers
  static void setCachedReferralCode(String? code) {
    if (code != null && code.trim().isNotEmpty) {
      _cachedCurrentRefCode = code.trim();
    }
  }

  /// Get cached referral code or empty string
  static String getCurrentReferralCode() {
    return _cachedCurrentRefCode ?? '';
  }

  /// Standardized bottom footer appended across every sharing feature in the app.
  static String getInviteFooter({
    String? referralCode,
    String? fallbackId,
    String? referralUrl,
  }) {
    final cleanCode = (referralCode != null && referralCode.trim().isNotEmpty)
        ? referralCode.trim()
        : ((fallbackId != null && fallbackId.trim().isNotEmpty)
              ? fallbackId.trim()
              : getCurrentReferralCode());
    final link = referralUrl ?? getReferralUrl(cleanCode);
    final effectiveCode = cleanCode.isNotEmpty ? cleanCode : 'PEERS';

    return "👉 Join Peers Global 🔗 $link \n"
        "or enter Invite Code: $effectiveCode";
  }

  /// Single centralized sharing message used across the entire app.
  ///
  /// Any change made here updates the text everywhere automatically.
  static String getShareMessage({
    required String code,
    String? referralUrl,
    String? displayName,
    bool isOwn = true,
  }) {
    final cleanCode = code.trim();
    if (cleanCode.isNotEmpty) {
      _cachedCurrentRefCode = cleanCode;
    }
    final footer = getInviteFooter(
      referralCode: cleanCode,
      referralUrl: referralUrl,
    );

    return "Hey,\n"
        "I’m part of Peers Global, World’s First Community of Collaboration, where we follow the powerful LSR model, because it is proven that if you want to grow your business, you must grow your Learning, Sales and Resources.\n\n"
        "I want you to experience Peers and take your business from local to global through the power of collaboration.\n\n"
        "$footer";
  }

  /// Centralized share subject.
  static String getShareSubject({String? displayName, bool isOwn = true}) {
    if (!isOwn && displayName != null && displayName.trim().isNotEmpty) {
      return 'Join ${displayName.trim()} on Peers Global';
    }

    return 'Join me on Peers Global';
  }

  /// Generates a high-quality branded QR card image file saved to temporary storage.
  static Future<File?> generateQrCardFile({
    required String code,
    required String referralUrl,
    String? displayName,
  }) async {
    try {
      const double width = 720;
      const double height = 860;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));

      // 1. Full canvas background
      final bgPaint = Paint()..color = const Color(0xFFF8FAFC);
      canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), bgPaint);

      // 2. Card container with rounded corners and border
      final cardRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 28, width - 56, height - 56),
        const Radius.circular(24),
      );

      final cardBgPaint = Paint()..color = Colors.white;
      canvas.drawRRect(cardRect, cardBgPaint);

      // Top brand gradient accent bar
      final gradientPaint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF0072FF), Color(0xFF00C6FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(const Rect.fromLTWH(28, 28, width - 56, 12));

      final topBarRRect = RRect.fromRectAndCorners(
        const Rect.fromLTWH(28, 28, width - 56, 12),
        topLeft: const Radius.circular(24),
        topRight: const Radius.circular(24),
      );
      canvas.drawRRect(topBarRRect, gradientPaint);

      // Border outline
      final borderPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRRect(cardRect, borderPaint);

      // 3. Header text: "PEERS GLOBAL"
      final titlePainter = TextPainter(
        text: const TextSpan(
          text: 'PEERS GLOBAL',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: width - 80);
      titlePainter.paint(canvas, Offset((width - titlePainter.width) / 2, 65));

      // Subtitle
      final subPainter = TextPainter(
        text: const TextSpan(
          text: "World's First Community of Collaboration",
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: width - 80);
      subPainter.paint(canvas, Offset((width - subPainter.width) / 2, 100));

      double qrTop = 145;
      if (displayName != null && displayName.trim().isNotEmpty) {
        final namePainter = TextPainter(
          text: TextSpan(
            text: displayName.trim(),
            style: const TextStyle(
              color: Color(0xFF0072FF),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout(maxWidth: width - 80);
        namePainter.paint(canvas, Offset((width - namePainter.width) / 2, 130));
        qrTop = 168;
      }

      // 4. Draw QR Code
      const double qrSize = 380;
      final qrPainter = QrPainter(
        data: referralUrl,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
        gapless: true,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: Color(0xFF0F172A),
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.circle,
          color: Color(0xFF0F172A),
        ),
      );

      final qrOffset = Offset((width - qrSize) / 2, qrTop);
      canvas.save();
      canvas.translate(qrOffset.dx, qrOffset.dy);
      qrPainter.paint(canvas, const Size(qrSize, qrSize));
      canvas.restore();

      // 5. Draw Invite Code Pill below QR
      final double codePillTop = qrTop + qrSize + 22;
      final codePillRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(width / 2, codePillTop + 24),
          width: 320,
          height: 48,
        ),
        const Radius.circular(14),
      );
      final codePillBg = Paint()..color = const Color(0xFFF1F5F9);
      canvas.drawRRect(codePillRect, codePillBg);
      final codePillBorder = Paint()
        ..color = const Color(0xFF0072FF).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawRRect(codePillRect, codePillBorder);

      final codeTextPainter = TextPainter(
        text: TextSpan(
          text: 'INVITE CODE: ${code.isNotEmpty ? code : 'PEERS'}',
          style: const TextStyle(
            color: Color(0xFF0072FF),
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: 300);
      codeTextPainter.paint(
        canvas,
        Offset(
          (width - codeTextPainter.width) / 2,
          codePillTop + 24 - (codeTextPainter.height / 2),
        ),
      );

      // 6. Footer prompt
      final footerPainter = TextPainter(
        text: const TextSpan(
          text: 'Scan with camera or Peers App to connect & join',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: width - 80);
      footerPainter.paint(
        canvas,
        Offset((width - footerPainter.width) / 2, height - 66),
      );

      // Render image & write to temporary file
      final picture = recorder.endRecording();
      final ui.Image img = await picture.toImage(width.toInt(), height.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final cleanCode = (code.isNotEmpty ? code : 'peers').replaceAll(
        RegExp(r'[^a-zA-Z0-9]'),
        '_',
      );
      final filePath =
          '${tempDir.path}/peers_qr_${cleanCode}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes, flush: true);
      return file;
    } catch (e) {
      debugPrint('[InviteShareHelper] Error generating QR card file: $e');
      return null;
    }
  }

  /// Convenience method to share with a generated QR card image file and text.
  static Future<void> shareWithQrCard({
    required String code,
    String? referralUrl,
    String? displayName,
    bool isOwn = true,
  }) async {
    final cleanCode = code.trim();
    final link = referralUrl ?? getReferralUrl(cleanCode);
    final qrFile = await generateQrCardFile(
      code: cleanCode,
      referralUrl: link,
      displayName: displayName,
    );

    List<XFile>? files;
    if (qrFile != null && await qrFile.exists()) {
      files = [
        XFile(qrFile.path, mimeType: 'image/png', name: 'peers_qr_card.png'),
      ];
    }

    await shareInvite(
      code: cleanCode,
      referralUrl: link,
      displayName: displayName,
      isOwn: isOwn,
      files: files,
    );
  }

  /// Centralized share method using SharePlus.
  static Future<void> shareInvite({
    required String code,
    String? referralUrl,
    String? displayName,
    bool isOwn = true,
    List<XFile>? files,
  }) async {
    final text = getShareMessage(
      code: code,
      referralUrl: referralUrl,
      displayName: displayName,
      isOwn: isOwn,
    );

    final subject = getShareSubject(displayName: displayName, isOwn: isOwn);

    if (files != null && files.isNotEmpty) {
      await SharePlus.instance.share(
        ShareParams(files: files, text: text, subject: subject),
      );
    } else {
      await SharePlus.instance.share(ShareParams(text: text, subject: subject));
    }
  }
}
