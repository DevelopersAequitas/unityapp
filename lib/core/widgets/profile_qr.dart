import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ProfileQr extends StatelessWidget {
  final String shareUrl;
  final double size;

  const ProfileQr({super.key, required this.shareUrl, this.size = 200});

  @override
  Widget build(BuildContext context) {
    const qrGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF1E40AF),
        Color(0xFF2563EB),
        Color(0xFF7C3AED),
        Color(0xFFD946EF),
        Color(0xFFE11D48),
      ],
      stops: [0.0, 0.25, 0.55, 0.80, 1.0],
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => qrGradient.createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: QrImageView(
            data: shareUrl,
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            size: size,
            padding: const EdgeInsets.all(4),
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.circle,
              color: Colors.black,
            ),
          ),
        ),
        Container(
          width: size * .22,
          height: size * .22,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/icon-bg.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  Image.asset('assets/images/icon.png', fit: BoxFit.contain),
            ),
          ),
        ),
      ],
    );
  }
}
