import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circles/presentation/bloc/circles_bloc.dart';
import 'package:unity/features/circles/presentation/bloc/circles_state.dart';
import 'package:unity/features/circles/presentation/bloc/circles_event.dart';
import 'package:unity/features/circles/domain/entities/circle_entity.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_dialog.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'circle_join_card.dart';
import 'join_circle_error_state.dart';

enum JoinCircleFilterType { industry, interest }

class JoinCircleList extends StatelessWidget {
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final double verticalPadding;
  final TextEditingController searchController;
  final JoinCircleFilterType filterType;

  const JoinCircleList({
    super.key,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.searchController,
    required this.filterType,
  });

  bool _isIndustryCircle(CircleEntity circle) {
    if (circle.industryTag.isNotEmpty) return true;
    return circle.categories.any((cat) {
      final name =
          (cat['category_name'] ?? cat['name'] ?? '').toString().toLowerCase();
      return name.isNotEmpty &&
          !name.contains('interest') &&
          !name.contains('hobby') &&
          !name.contains('passion');
    });
  }

  bool _isInterestCircle(CircleEntity circle) {
    final hasInterestCategory = circle.categories.any((cat) {
      final name =
          (cat['category_name'] ?? cat['name'] ?? '').toString().toLowerCase();
      return name.contains('interest') ||
          name.contains('hobby') ||
          name.contains('passion') ||
          name.contains('community');
    });
    if (hasInterestCategory) return true;
    return circle.industryTag.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        if (state is CirclesLoading) {
          return _buildShimmerLoader();
        }
        if (state is CirclesSuccess) {
          final query = searchController.text.trim().toLowerCase();

          // Step 1: Filter out already-joined circles
          final unjoined = state.allCircles.where((circle) {
            final joined = circle.isJoined ||
                state.myCircles.any((c) => c.id == circle.id) ||
                state.joinRequests.any((r) {
                  if (r.circleId != circle.id) return false;
                  final p = r.paymentStatus.toLowerCase();
                  return p == 'paid' || p == 'success' || p == 'completed';
                });
            return !joined;
          }).toList();

          // Step 2: Filter by tab type (Industry vs Interest)
          final filteredByTab = unjoined.where((circle) {
            return filterType == JoinCircleFilterType.industry
                ? _isIndustryCircle(circle)
                : _isInterestCircle(circle);
          }).toList();

          // Step 3: Apply search query
          final filtered = filteredByTab.where((circle) {
            if (query.isNotEmpty) {
              final name = circle.name.toLowerCase().contains(query);
              final city = circle.cityName.toLowerCase().contains(query);
              final tag = circle.tagline.toLowerCase().contains(query);
              final industry = circle.industryTag.toLowerCase().contains(query);
              return name || city || tag || industry;
            }
            return true;
          }).toList();

          if (filtered.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<CirclesBloc>().add(
                    const FetchCirclesDataEvent(silent: true),
                  );
            },
            child: ListView.builder(
              padding: EdgeInsets.symmetric(
                vertical: verticalPadding,
              ).copyWith(bottom: verticalPadding + scaleFor(100)),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final circle = filtered[index];
                final isPending = state.joinRequests.any((r) =>
                    r.circleId == circle.id &&
                    (r.status.toLowerCase().startsWith('pending') ||
                     r.status.toLowerCase() == 'requested' ||
                     r.status.toLowerCase() == 'submitted'));

                return CircleJoinCard(
                  circle: circle,
                  isPending: isPending,
                  scaleFor: scaleFor,
                  horizontalPadding: horizontalPadding,
                  onJoin: () => _triggerJoinFlow(context, circle),
                );
              },
            ),
          );
        }
        if (state is CirclesError) {
          return JoinCircleErrorState(
            errorMessage: state.message,
            onRetry: () => context.read<CirclesBloc>().add(
                  const FetchCirclesDataEvent(silent: false),
                ),
            scaleFor: scaleFor,
            horizontalPadding: horizontalPadding,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyState() {
    final isIndustry = filterType == JoinCircleFilterType.industry;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isIndustry
                  ? Icons.business_center_outlined
                  : Icons.interests_outlined,
              size: scaleFor(56),
              color: AppColor.primary.withValues(alpha: 0.18),
            ),
            SizedBox(height: scaleFor(16)),
            Text(
              isIndustry
                  ? 'No Industry Circles Found'
                  : 'No Interest Circles Found',
              style: AppTypography.title.semiBold.withColor(
                AppColor.textHeading,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              isIndustry
                  ? 'There are no industry-specific circles available to join right now.'
                  : 'There are no interest-specific circles available to join right now.',
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: scaleFor(8),
      ),
      itemCount: 4,
      itemBuilder: (context, index) => Padding(
        padding: EdgeInsets.symmetric(
          vertical: scaleFor(6),
        ),
        child: Container(
          padding: EdgeInsets.all(scaleFor(14)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ShimmerContainer(
                width: scaleFor(44),
                height: scaleFor(44),
                borderRadius: 12,
              ),
              SizedBox(width: scaleFor(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(
                      width: scaleFor(120),
                      height: scaleFor(14),
                      borderRadius: 4,
                    ),
                    SizedBox(height: scaleFor(6)),
                    ShimmerContainer(
                      width: scaleFor(180),
                      height: scaleFor(12),
                      borderRadius: 4,
                    ),
                    SizedBox(height: scaleFor(8)),
                    ShimmerContainer(
                      width: scaleFor(60),
                      height: scaleFor(16),
                      borderRadius: 6,
                    ),
                  ],
                ),
              ),
              SizedBox(width: scaleFor(10)),
              ShimmerContainer(
                width: scaleFor(60),
                height: scaleFor(30),
                borderRadius: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _triggerJoinFlow(BuildContext context, CircleEntity circle) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) {
        await showSubscriptionBottomSheet(context);
      }
      return;
    }
    if (!context.mounted) return;
    final defaultCat = circle.categories.isNotEmpty ? circle.categories.first : null;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BlocProvider(
        create: (dialogContext) =>
            CircleJoinBloc(CircleJoinRepositoryImpl(ApiService()))..add(
              FetchCategoriesEvent(
                circle.id,
                defaultSectorName: defaultCat != null
                    ? (defaultCat['category_name'] ?? defaultCat['name'])?.toString()
                    : null,
                defaultSectorId: defaultCat != null
                    ? int.tryParse(defaultCat['id']?.toString() ?? '')
                    : null,
              ),
            ),
        child: CircleJoinDialog(circleId: circle.id),
      ),
    );

    if (result == true && context.mounted) {
      context.read<CirclesBloc>().add(const FetchCirclesDataEvent(silent: true));
    }
  }
}
