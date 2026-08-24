import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/testimonials/domain/entities/testimonial.dart';
import 'package:unity/features/testimonials/presentation/bloc/testimonial_bloc.dart';
import 'package:unity/features/testimonials/presentation/bloc/testimonial_event.dart';
import 'package:unity/features/testimonials/presentation/bloc/testimonial_state.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class ProfileTestimonialsSection extends StatefulWidget {
  final String userId;
  final bool isOwnProfile;
  final String? memberName;
  final double Function(double)? scaleFor;

  const ProfileTestimonialsSection({
    super.key,
    required this.userId,
    required this.isOwnProfile,
    this.memberName,
    this.scaleFor,
  });

  @override
  State<ProfileTestimonialsSection> createState() =>
      _ProfileTestimonialsSectionState();
}

class _ProfileTestimonialsSectionState
    extends State<ProfileTestimonialsSection> {
  @override
  void initState() {
    super.initState();
    _fetchTestimonials();
  }

  @override
  void didUpdateWidget(covariant ProfileTestimonialsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _fetchTestimonials();
    }
  }

  void _fetchTestimonials({bool isRefresh = false}) {
    if (widget.userId.isNotEmpty) {
      context.read<TestimonialBloc>().add(
            FetchUserTestimonialsEvent(
              userId: widget.userId,
              isRefresh: isRefresh,
            ),
          );
    }
  }

  double _s(double value) =>
      widget.scaleFor != null ? widget.scaleFor!(value) : value;

  @override
  Widget build(BuildContext context) {
    if (!AppConfigService.instance.isFeatureEnabled('testimonials')) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<TestimonialBloc, TestimonialState>(
      builder: (context, state) {
        final isLoading = state.isUserLoadingMap[widget.userId] ?? false;
        final testimonials =
            state.userTestimonialsMap[widget.userId] ?? const [];

        if (isLoading && testimonials.isEmpty) {
          return _buildLoadingSkeleton();
        }

        if (testimonials.isEmpty) {
          if (widget.isOwnProfile) {
            return const SizedBox.shrink();
          }
          // On peer profile, show a prompt to give a testimonial if none exist
          return _buildEmptyPeerPrompt();
        }

        final title = AppConfigService.instance
            .translate('testimonials', 'Testimonials')
            .toUpperCase();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: _s(20)),
            // Section Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: _s(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: _s(10.5),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${testimonials.length}',
                          style: TextStyle(
                            fontSize: _s(9.5),
                            fontWeight: FontWeight.w700,
                            color: AppColor.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.isOwnProfile)
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TestimonialsScreen(),
                          ),
                        );
                      },
                      child: Text(
                        AppConfigService.instance
                            .translate('view_all', 'View All'),
                        style: TextStyle(
                          fontSize: _s(12),
                          fontWeight: FontWeight.w600,
                          color: AppColor.primary,
                        ),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TestimonialFormScreen(
                              toUserId: widget.userId,
                            ),
                          ),
                        ).then((_) {
                          if (mounted) {
                            _fetchTestimonials(isRefresh: true);
                          }
                        });
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Iconsax.edit_2,
                            size: _s(13),
                            color: AppColor.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppConfigService.instance.translate(
                              'give_testimonial',
                              'Give Testimonial',
                            ),
                            style: TextStyle(
                              fontSize: _s(11.5),
                              fontWeight: FontWeight.w600,
                              color: AppColor.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: _s(10)),
            // Horizontal Scroll List
            SizedBox(
              height: _s(155),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: _s(16)),
                itemCount: testimonials.length,
                separatorBuilder: (context, index) => SizedBox(width: _s(12)),
                itemBuilder: (context, index) {
                  final item = testimonials[index];
                  return _buildTestimonialCard(context, item);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTestimonialCard(BuildContext context, Testimonial item) {
    final photoUrl = item.otherUserProfilePhotoUrl;

    return Container(
      width: _s(275),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showTestimonialDetailsDialog(context, item),
          child: Stack(
            children: [
              // Quote watermark
              Positioned(
                right: 12,
                top: 8,
                child: Icon(
                  Icons.format_quote_rounded,
                  size: 32,
                  color: AppColor.primary.withValues(alpha: 0.1),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(_s(13)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Giver Header Row
                    Row(
                      children: [
                        CircleAvatar(
                          radius: _s(AppAvatarSizes.small),
                          backgroundColor:
                              AppColor.primary.withValues(alpha: 0.1),
                          backgroundImage: photoUrl != null &&
                                  photoUrl.isNotEmpty &&
                                  photoUrl.startsWith('http')
                              ? NetworkImage(photoUrl) as ImageProvider
                              : null,
                          child: photoUrl == null ||
                                  photoUrl.isEmpty ||
                                  !photoUrl.startsWith('http')
                              ? Icon(
                                  Icons.person,
                                  size: _s(18),
                                  color: AppColor.primary,
                                )
                              : null,
                        ),
                        SizedBox(width: _s(9)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.otherUserName,
                                style: TextStyle(
                                  fontSize: _s(13),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                item.formattedDate,
                                style: TextStyle(
                                  fontSize: _s(10.5),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: _s(10)),
                    // Testimonial Content
                    Expanded(
                      child: Text(
                        item.content,
                        style: TextStyle(
                          fontSize: _s(12),
                          height: 1.35,
                          color: AppColor.textPrimary.withValues(alpha: 0.88),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Media attached indicator
                    if (item.mediaItems.isNotEmpty) ...[
                      SizedBox(height: _s(4)),
                      Row(
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: _s(12),
                            color: AppColor.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Photo attached',
                            style: TextStyle(
                              fontSize: _s(10),
                              fontWeight: FontWeight.w500,
                              color: AppColor.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyPeerPrompt() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _s(16), vertical: _s(12)),
      child: Container(
        padding: EdgeInsets.all(_s(14)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColor.primary.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.rate_review_outlined,
                size: 20,
                color: AppColor.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Give a Testimonial',
                    style: TextStyle(
                      fontSize: _s(13),
                      fontWeight: FontWeight.w600,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  Text(
                    'Share your experience working with ${widget.memberName ?? 'this peer'}.',
                    style: TextStyle(
                      fontSize: _s(11),
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TestimonialFormScreen(
                      toUserId: widget.userId,
                    ),
                  ),
                ).then((_) => _fetchTestimonials());
              },
              style: TextButton.styleFrom(
                backgroundColor: AppColor.primary.withValues(alpha: 0.08),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Write',
                style: TextStyle(
                  fontSize: _s(11.5),
                  fontWeight: FontWeight.w700,
                  color: AppColor.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: _s(20)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: _s(16)),
          child: ShimmerWidget.rectangular(
            height: _s(14),
            width: _s(120),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(height: _s(10)),
        SizedBox(
          height: _s(150),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: _s(16)),
            itemCount: 2,
            separatorBuilder: (context, index) => SizedBox(width: _s(12)),
            itemBuilder: (context, index) => ShimmerWidget.rectangular(
              height: _s(150),
              width: _s(275),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  void _showTestimonialDetailsDialog(BuildContext context, Testimonial item) {
    final photoUrl = item.otherUserProfilePhotoUrl;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColor.primary.withValues(alpha: 0.1),
                  backgroundImage: photoUrl != null &&
                          photoUrl.isNotEmpty &&
                          photoUrl.startsWith('http')
                      ? NetworkImage(photoUrl) as ImageProvider
                      : null,
                  child: photoUrl == null ||
                          photoUrl.isEmpty ||
                          !photoUrl.startsWith('http')
                      ? Icon(Icons.person, size: 24, color: AppColor.primary)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.otherUserName,
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.formattedDate,
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            // Full Content
            Text(
              item.content,
              style: AppTypography.body.copyWith(
                fontSize: 14.5,
                height: 1.5,
                color: AppColor.textPrimary,
              ),
            ),
            if (item.mediaItems.isNotEmpty) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    '${ApiEndpoints.baseUrl}/files/${item.mediaItems.first['id']}',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
