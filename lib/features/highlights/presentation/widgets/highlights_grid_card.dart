import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../menu/presentation/bloc/menu_bloc.dart';
import '../../../menu/presentation/bloc/menu_state.dart';
import '../../domain/entities/highlight_section.dart';

class HighlightsGridCard extends StatelessWidget {
  final HighlightSection item;
  final int index;
  final VoidCallback onTap;

  const HighlightsGridCard({
    super.key,
    required this.item,
    this.index = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: AppColor.primaryBlue.withValues(alpha: 0.12),
        highlightColor: AppColor.primaryBlue.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildIconBadge(isDark),
              const SizedBox(height: 5),
              // Dense 4-column grid: the label box only fits two lines at
              // the default text size, so cap system font scaling here to
              // avoid clipped descenders and mid-word breaks.
              SizedBox(
                height: 28,
                child: Center(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.0,
                    child: Text(
                    item.title,
                    style: AppTypography.labelSmall.copyWith(
                      color: isDark
                          ? AppColor.darkTextPrimary
                          : const Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                      fontSize: 11,
                      letterSpacing: -0.1,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconBadge(bool isDark) {
    final assetImage = item.assetImage;
    final isCoin =
        item.id.contains('coin') || item.title.toLowerCase().contains('coin');
    final bool hasAsset =
        (assetImage != null && assetImage.isNotEmpty) || isCoin;

    Widget iconWidget;
    if (hasAsset) {
      if (assetImage != null && assetImage.toLowerCase().endsWith('.svg')) {
        iconWidget = SvgPicture.asset(
          assetImage,
          width: isCoin ? 42 : 46,
          height: isCoin ? 42 : 46,
          fit: BoxFit.contain,
        );
      } else {
        iconWidget = Image.asset(
          assetImage ?? 'assets/images/coin.png',
          width: isCoin ? 42 : 46,
          height: isCoin ? 42 : 46,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => ShaderMask(
            shaderCallback: (bounds) => AppColor.brandGradient.createShader(
              Rect.fromLTWH(0, 0, bounds.width, bounds.height),
            ),
            child: Icon(item.icon, size: 30, color: Colors.white),
          ),
        );
      }
    } else {
      iconWidget = ShaderMask(
        shaderCallback: (bounds) => AppColor.brandGradient.createShader(
          Rect.fromLTWH(0, 0, bounds.width, bounds.height),
        ),
        child: Icon(item.icon, size: 30, color: Colors.white),
      );
    }

    // PhonePe style unified smooth tile container
    final badgeContent = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE2E8F0).withValues(alpha: 0.9),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(child: iconWidget),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        badgeContent,
        if (item.isLocked)
          Positioned(
            top: -2,
            right: -2,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 9,
                color: Colors.white,
              ),
            ),
          ),
        if (item.id == 'meeting_schedule' ||
            item.id == 'p2p_meeting' ||
            item.id == 'p2p_meetings' ||
            item.id == 'p2p' ||
            item.id == 'circulars')
          BlocBuilder<MenuBloc, MenuState>(
            builder: (context, menuState) {
              final count = item.id == 'circulars'
                  ? menuState.summary.unreadCircularsCount
                  : menuState.summary.meetingRequestsCount;
              if (count <= 0) return const SizedBox.shrink();

              return Positioned(
                top: -3,
                right: -3,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.error,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? AppColor.darkSurface : Colors.white,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Center(
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
