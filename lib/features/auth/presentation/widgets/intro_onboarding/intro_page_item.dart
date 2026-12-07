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

    final image = imageAsset.endsWith('.svg')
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
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(
                Icons.hub_outlined,
                size: 100,
                color: AppColor.primaryBlue,
              ),
            ),
          );

    // Image takes whatever space is left; text sits below it (never over it)
    // and a fixed strip at the bottom is reserved for the IntroNavBar.
    return ColoredBox(
      color: bgColor,
      child: SafeArea(
        top: false,
        child: ResponsiveContainer(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    image,
                    // Soft fade so the picture melts into the page colour.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 90,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [bgColor.withValues(alpha: 0.0), bgColor],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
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
                      maxLines: 3,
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
              const SizedBox(height: 128),
            ],
          ),
        ),
      ),
    );
  }
}
