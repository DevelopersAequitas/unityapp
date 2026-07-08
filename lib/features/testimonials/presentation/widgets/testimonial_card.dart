import 'package:unity/core/constants/api_endpoints.dart';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import '../../domain/entities/testimonial.dart';

class TestimonialCard extends StatelessWidget {
  final Testimonial testimonial;
  final int index;
  final VoidCallback? onTap;
  final Function(String) onImageTap;

  const TestimonialCard({
    super.key,
    required this.testimonial,
    required this.index,
    this.onTap,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = testimonial.otherUserProfilePhotoUrl;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 40)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (photoUrl != null && photoUrl.isNotEmpty) {
                            onImageTap(photoUrl);
                          }
                        },
                        child: CircleAvatar(
                          radius: AppAvatarSizes.medium,
                          backgroundColor: AppColor.primaryUltraLight,
                          backgroundImage:
                              photoUrl != null &&
                                  photoUrl.isNotEmpty &&
                                  photoUrl.startsWith('http')
                              ? NetworkImage(photoUrl) as ImageProvider
                              : null,
                          child:
                              photoUrl == null ||
                                  photoUrl.isEmpty ||
                                  !photoUrl.startsWith('http')
                              ? Icon(
                                  Icons.person,
                                  size: 22,
                                  color: AppColor.primary,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              testimonial.otherUserName,
                              style: AppTypography.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 12,
                                  color: AppColor.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  testimonial.formattedDate,
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: testimonial.isGiven
                                ? AppColor.buttonbackgroundcolor
                                : AppColor.buttonbackgroundcolor.withValues(
                                    alpha: 0.3,
                                  ),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              testimonial.isGiven
                                  ? Icons.north_east_rounded
                                  : Icons.south_west_rounded,
                              size: 12,
                              color: AppColor.buttonbackgroundcolor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              testimonial.isGiven ? 'Given' : 'Received',
                              style: AppTypography.labelSmall.semiBold
                                  .withColor(AppColor.buttonbackgroundcolor),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(testimonial.content, style: AppTypography.body),
                  if (testimonial.mediaItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        final mediaUrl =
                            '${ApiEndpoints.baseUrl}/files/${testimonial.mediaItems.first['id']}';
                        onImageTap(mediaUrl);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                '${ApiEndpoints.baseUrl}/files/${testimonial.mediaItems.first['id']}',
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        color: AppColor.backgroundLight,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            value:
                                                loadingProgress
                                                        .expectedTotalBytes !=
                                                    null
                                                ? loadingProgress
                                                          .cumulativeBytesLoaded /
                                                      loadingProgress
                                                          .expectedTotalBytes!
                                                : null,
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  AppColor
                                                      .buttonbackgroundcolor,
                                                ),
                                          ),
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: AppColor.backgroundLight,
                                    child: Center(
                                      child: Icon(
                                        Icons.broken_image_rounded,
                                        size: 32,
                                        color: AppColor.iconSecondary,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.fullscreen,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
