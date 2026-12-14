import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/testimonials_bloc.dart';
import '../bloc/testimonials_event.dart';
import '../bloc/testimonials_state.dart';
import 'testimonial_card.dart';

class TestimonialsCard extends StatelessWidget {
  final String? peerId;
  final String? peerName;
  final String? peerCompany;
  final String? peerPhotoUrl;
  final bool isOwnProfile;
  final VoidCallback? onViewMore;

  const TestimonialsCard({
    super.key,
    this.peerId,
    this.peerName,
    this.peerCompany,
    this.peerPhotoUrl,
    this.isOwnProfile = false,
    this.onViewMore,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TestimonialsBloc, TestimonialsState>(
      builder: (context, state) {
        if (state.receivedStatus == TestimonialsStatus.loading &&
            state.testimonials.isEmpty) {
          return _buildLoadingSkeleton();
        }

        final items = state.testimonials;
        if (isOwnProfile && state.testimonials.isEmpty) return const SizedBox.shrink();
        final displayItems = items.take(3).toList();
        final canAddTestimonial =
            !isOwnProfile && peerId != null && peerId!.isNotEmpty;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.lightSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColor.lightBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.rate_review_outlined,
                    size: 18,
                    color: AppColor.primaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Received Testimonials',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: AppColor.lightTextPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (canAddTestimonial)
                    InkWell(
                      onTap: () => _navigateToAddTestimonial(context),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primaryBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded,
                                size: 14, color: Colors.white),
                            SizedBox(width: 3),
                            Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (items.isNotEmpty)
                    GestureDetector(
                      onTap: onViewMore ?? () => _navigateToTestimonials(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${items.length}',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColor.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColor.lightSurfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.rate_review_outlined,
                        size: 26,
                        color: AppColor.lightTextTertiary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No testimonials received yet',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColor.lightTextTertiary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (canAddTestimonial) ...[
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => _navigateToAddTestimonial(context),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text(
                            'Add Testimonial',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            minimumSize: const Size(0, 32),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else ...[
                ...displayItems.map((t) =>
                    TestimonialCard(testimonial: t, tabType: 'received')),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: SizedBox(
                    width: double.infinity,
                    height: 36,
                    child: OutlinedButton(
                      onPressed:
                          onViewMore ?? () => _navigateToTestimonials(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColor.primaryBlue,
                        side: const BorderSide(
                            color: AppColor.primaryBlue, width: 0.9),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        'View All (${items.length})',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _navigateToAddTestimonial(BuildContext context) {
    if (peerId == null || peerId!.isEmpty) return;
    Navigator.pushNamed(
      context,
      AppRoutes.addTestimonial,
      arguments: {
        'to_user_id': peerId,
        'peer_id': peerId,
        'toUserId': peerId,
        'peerId': peerId,
        'peer_name': peerName ?? 'Peer',
        'to_user_name': peerName ?? 'Peer',
        'displayName': peerName ?? 'Peer',
        'company_name': peerCompany ?? '',
        'to_user_company': peerCompany ?? '',
        'avatar_url': peerPhotoUrl,
        'profilePhotoUrl': peerPhotoUrl,
      },
    ).then((result) {
      if (result != null && context.mounted && peerId != null) {
        context
            .read<TestimonialsBloc>()
            .add(TestimonialsFetchUserRequested(peerId!));
      }
    });
  }

  void _navigateToTestimonials(BuildContext context) {
    if (!isOwnProfile && peerId != null && peerId!.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.peerTestimonials,
        arguments: {
          'peerId': peerId,
          'peerName': peerName ?? 'Peer',
        },
      );
    } else {
      Navigator.pushNamed(
        context,
        AppRoutes.testimonials,
      );
    }
  }

  Widget _buildLoadingSkeleton() {
    return Container(
      height: 80,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColor.primaryBlue),
        ),
      ),
    );
  }
}
