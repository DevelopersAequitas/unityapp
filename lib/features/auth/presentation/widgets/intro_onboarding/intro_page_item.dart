import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/responsive_container.dart';

class IntroPageItem extends StatelessWidget {
  final String imageAsset;
  final String title;
  final String description;

  const IntroPageItem({
    super.key,
    required this.imageAsset,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    const bgColor = AppColor.lightBackground;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Onboarding visual: fit cleanly without cropping width-wise
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 168,
          child: imageAsset.endsWith('.svg')
              ? Center(
                  child: SvgPicture.asset(
                    imageAsset,
                    fit: BoxFit.contain,
                    placeholderBuilder: (_) => const Icon(
                      Icons.hub_outlined,
                      size: 100,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                )
              : Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.hub_outlined,
                      size: 100,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                ),
        ),

        // Smooth bottom fade into AppColor.lightBackground (use transparent white, not Colors.transparent black)
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.68, 0.75, 0.80, 1.0],
                  colors: [
                    bgColor.withValues(alpha: 0.0),
                    bgColor.withValues(alpha: 0.0),
                    bgColor.withValues(alpha: 0.85),
                    bgColor,
                    bgColor,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Bottom headline & description above IntroNavBar
        SafeArea(
          top: false,
          child: ResponsiveContainer(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 128),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.displayMedium.copyWith(
                      color: AppColor.lightTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.lightTextSecondary,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
