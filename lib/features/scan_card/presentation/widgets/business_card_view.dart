import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/card_details.dart';
import 'card_face_qr.dart';

/// A business card, drawn as a real card: always the proportions of a printed
/// one (3.5 x 2 inches), whatever the screen. It is laid out once on a small
/// fixed sheet and scaled to the width it is given, so the type, the spacing
/// and the margins stay in the same proportion as on paper. The company and a
/// monogram sit on top, the name and role in the middle, and the contact lines
/// along the bottom. A line that is too long is cut, never wrapped, because a
/// printed card has no room to grow.
class BusinessCardView extends StatelessWidget {
  /// Width over height of a printed business card.
  static const double aspect = 1.75;

  /// The sheet the card is laid out on, before it is scaled to the screen.
  static const double _w = 350;
  static const double _h = 200;

  final CardDetails details;

  /// When given, a small QR code of this is printed in the bottom corner.
  final String qrData;

  /// The invite code shown under that QR code.
  final String qrCode;

  const BusinessCardView({
    super.key,
    required this.details,
    this.qrData = '',
    this.qrCode = '',
  });

  @override
  Widget build(BuildContext context) {
    final deep = Color.lerp(AppColor.primaryBlue, AppColor.black, 0.4)!;
    final rows = <(IconData, String)>[
      if (details.phone.isNotEmpty) (Icons.phone_outlined, details.phone),
      if (details.email.isNotEmpty) (Icons.mail_outline, details.email),
      if (details.website.isNotEmpty) (Icons.language, details.website),
      if (details.address.isNotEmpty) (Icons.place_outlined, details.address),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: deep.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: aspect,
          // The card is a picture: the phone's text size does not change it.
          child: MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.noScaling),
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: _w,
                height: _h,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColor.primaryBlue, deep],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -40,
                        child: _Ring(size: 130, alpha: 0.07),
                      ),
                      Positioned(
                        left: -40,
                        bottom: -70,
                        child: _Ring(size: 150, alpha: 0.05),
                      ),
                      if (qrData.isNotEmpty)
                        Positioned(
                          right: 20,
                          bottom: 14,
                          child: CardFaceQr(data: qrData, code: qrCode),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Top(details: details),
                            const SizedBox(height: 6),
                            _Name(details: details),
                            const Spacer(),
                            for (final (icon, text) in rows)
                              Padding(
                                // Keeps the lines clear of the QR code.
                                padding: EdgeInsets.only(
                                  right: qrData.isEmpty ? 0 : 72,
                                ),
                                child: _Contact(icon: icon, text: text),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The company on the left, in small capitals, and a monogram on the right.
class _Top extends StatelessWidget {
  final CardDetails details;

  const _Top({required this.details});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          Expanded(
            child: Text(
              details.company.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.white.withValues(alpha: 0.85),
                fontSize: 9,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColor.white.withValues(alpha: 0.16),
              border: Border.all(color: AppColor.white.withValues(alpha: 0.5)),
            ),
            child: SizedBox(
              width: 30,
              height: 30,
              child: Center(
                child: Text(
                  details.initials.isEmpty ? '?' : details.initials,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColor.white,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The name, with a short accent rule and the job title beneath. A long name
/// is shrunk to fit on one line, as it would be set on a printed card.
class _Name extends StatelessWidget {
  final CardDetails details;

  const _Name({required this.details});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              details.name,
              maxLines: 1,
              style: AppTypography.titleMedium.copyWith(
                color: AppColor.white,
                fontSize: 18,
                height: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: 28,
          height: 2,
          decoration: BoxDecoration(
            color: AppColor.primaryPink,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        if (details.jobTitle.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            details.jobTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.white.withValues(alpha: 0.9),
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Contact({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 11, color: AppColor.white.withValues(alpha: 0.85)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.white,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double size;
  final double alpha;

  const _Ring({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColor.white.withValues(alpha: alpha),
      ),
    );
  }
}
