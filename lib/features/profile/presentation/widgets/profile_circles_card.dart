import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/services/app_navigation_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../circles/domain/entities/circle_entity.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_event.dart';
import '../../../circles/presentation/bloc/circles_state.dart';
import '../../../circles/presentation/widgets/circle_icon_helper.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileCirclesCard extends StatefulWidget {
  final ProfileEntity? profile;
  final bool hideIfEmpty;
  final bool isOwnProfile;

  const ProfileCirclesCard({
    super.key,
    this.profile,
    this.hideIfEmpty = false,
    this.isOwnProfile = true,
  });

  @override
  State<ProfileCirclesCard> createState() => _ProfileCirclesCardState();
}

class _ProfileCirclesCardState extends State<ProfileCirclesCard> {
  @override
  void initState() {
    super.initState();
    if (widget.isOwnProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final circlesBloc = context.read<CirclesBloc>();
        if (circlesBloc.state.status == CirclesStatus.initial) {
          circlesBloc.add(const CirclesFetchRequested());
        }
      });
    }
  }

  void _navigateToJoinedCircles(BuildContext context) {
    Navigator.pushNamed(
      context,
      AppRoutes.circles,
      arguments: 0,
    );
  }

  void _navigateToCircleDetail(BuildContext context, CircleEntity circle) {
    Navigator.pushNamed(
      context,
      AppRoutes.circleDetails,
      arguments: circle,
    );
  }

  bool get _hasProfileFallback {
    final p = widget.profile;
    if (p == null) return false;
    if (p.circleMemberships.isNotEmpty) return true;
    final active = p.activeCircle;
    return active != null &&
        active.name.trim().isNotEmpty &&
        active.id.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwnProfile) {
      return _buildPeerCirclesCard(context);
    }

    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        final circles = state.myCircles;
        final isLoading =
            state.status == CirclesStatus.loading && circles.isEmpty;

        if (widget.hideIfEmpty && circles.isEmpty && !isLoading) {
          return const SizedBox.shrink();
        }

        final totalCount = circles.length;
        final displayedCircles = circles.take(3).toList();
        final hasMore = totalCount > 3;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.lightSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColor.lightBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(
                totalCount: totalCount,
                hasMore: hasMore,
                onViewAll: () => _navigateToJoinedCircles(context),
              ),
              const SizedBox(height: 10),
              if (isLoading)
                _buildLoadingSkeleton()
              else if (circles.isNotEmpty) ...[
                ...displayedCircles.map(
                  (circle) => _buildCircleItem(context, circle),
                ),
                if (hasMore) ...[
                  const SizedBox(height: 4),
                  _buildMoreButton(
                    context: context,
                    totalCount: totalCount,
                    onTap: () => _navigateToJoinedCircles(context),
                  ),
                ],
              ] else if (widget.profile != null && _hasProfileFallback) ...[
                ..._buildProfileFallbackItems(context),
              ] else
                _buildEmptyState(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({
    required int totalCount,
    required bool hasMore,
    required VoidCallback onViewAll,
  }) {
    return Row(
      children: [
        const Icon(
          Icons.hub_outlined,
          size: 18,
          color: AppColor.primaryBlue,
        ),
        const SizedBox(width: 6),
        Text(
          'Joined Circles',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColor.lightTextPrimary,
          ),
        ),
        const Spacer(),
        if (totalCount > 0)
          GestureDetector(
            onTap: hasMore ? onViewAll : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColor.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$totalCount Circle${totalCount > 1 ? "s" : ""}',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColor.primaryBlue,
                  fontSize: 10.5,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCircleItem(BuildContext context, CircleEntity circle) {
    final config = CircleIconHelper.getCategoryConfig(
      circle.category,
      circle.circleKey,
    );
    final hasLogo = circle.logoUrl != null && circle.logoUrl!.trim().isNotEmpty;
    final location = circle.formattedLocation;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: AppColor.lightSurfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => _navigateToCircleDetail(context, circle),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColor.lightBorder.withValues(alpha: 0.7),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: config.bgTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: config.tintColor.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: hasLogo
                        ? CachedNetworkImage(
                            imageUrl: circle.logoUrl!,
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Center(
                              child: Icon(
                                config.icon,
                                size: 18,
                                color: config.tintColor,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              config.icon,
                              size: 18,
                              color: config.tintColor,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              circle.name,
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                color: AppColor.lightTextPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildStatusBadge(circle.membershipStatus),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (circle.category != null &&
                              circle.category!.trim().isNotEmpty) ...[
                            Flexible(
                              child: Text(
                                circle.category!.trim(),
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: AppColor.lightTextSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          if (circle.category != null &&
                              circle.category!.trim().isNotEmpty &&
                              location.isNotEmpty) ...[
                            Text(
                              ' • ',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 10,
                                color: AppColor.lightTextTertiary,
                              ),
                            ),
                          ],
                          if (location.isNotEmpty) ...[
                            Flexible(
                              child: Text(
                                location,
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: AppColor.lightTextTertiary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (circle.membersCount > 0) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.people_outline_rounded,
                              size: 11,
                              color: AppColor.lightTextTertiary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${circle.membersCount} members',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 10.5,
                                color: AppColor.lightTextTertiary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColor.lightTextTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final s = status.toLowerCase();
    final isPending = s == 'pending' || s == 'requested';
    final bg = isPending ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7);
    final text = isPending ? const Color(0xFFD97706) : const Color(0xFF16A34A);
    final label = isPending ? 'Pending' : 'Active';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 9.5,
          fontWeight: FontWeight.w500,
          color: text,
        ),
      ),
    );
  }

  Widget _buildMoreButton({
    required BuildContext context,
    required int totalCount,
    required VoidCallback onTap,
  }) {
    final remaining = totalCount - 3;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColor.primaryBlue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColor.primaryBlue.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'View All $totalCount Circles ($remaining More)',
              style: AppTypography.labelMedium.copyWith(
                color: AppColor.primaryBlue,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 14,
              color: AppColor.primaryBlue,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Column(
      children: List.generate(
        2,
        (index) => Container(
          margin: const EdgeInsets.only(bottom: 6),
          height: 48,
          decoration: BoxDecoration(
            color: AppColor.lightSurfaceSubtle,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColor.lightSurfaceSubtle,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            'No circle assigned yet',
            style: AppTypography.bodySmall.copyWith(
              fontSize: 11.5,
              color: AppColor.lightTextTertiary,
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () {
              final navigation = AppNavigationService.instance;
              if (navigation.hasTabSwitcher) {
                Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == AppRoutes.home);
                navigation.switchTab(3, circlesSubTab: 1);
              } else {
                Navigator.pushNamed(context, AppRoutes.circles, arguments: 1);
              }
            },
            child: Text(
              'Explore Circles',
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.primaryBlue,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildProfileFallbackItems(BuildContext context) {
    final profile = widget.profile!;
    final memberships = profile.circleMemberships;
    final hasActiveCircle = profile.activeCircle != null &&
        profile.activeCircle!.name.trim().isNotEmpty;

    if (memberships.isNotEmpty) {
      final displayed = memberships.take(3).toList();
      final hasMore = memberships.length > 3;
      return [
        ...displayed.map((m) => _buildMembershipRow(m)),
        if (hasMore) ...[
          const SizedBox(height: 4),
          _buildMoreButton(
            context: context,
            totalCount: memberships.length,
            onTap: () => _navigateToJoinedCircles(context),
          ),
        ],
      ];
    } else if (hasActiveCircle) {
      return [_buildActiveCircleFallback(profile)];
    }
    return [_buildEmptyState(context)];
  }

  Widget _buildMembershipRow(CircleMembershipEntity m) {
    final dateRange = AppDateFormatter.formatRange(
      m.joinedAt,
      m.expiresAt,
      defaultValue: 'Active',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.lightSurfaceSubtle,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  m.circleName,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: AppColor.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 11.5,
                color: AppColor.lightTextTertiary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  dateRange,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 10.5,
                    color: AppColor.lightTextTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveCircleFallback(ProfileEntity profile) {
    final active = profile.activeCircle!;
    final dateRange = AppDateFormatter.formatRange(
      profile.circleJoinedAt,
      profile.circleExpiresAt,
      defaultValue: 'Active',
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.lightSurfaceSubtle,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active.name,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: AppColor.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateRange,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 10.5,
                    color: AppColor.lightTextTertiary,
                  ),
                ),
              ],
            ),
          ),
          if (active.city?.name != null)
            Text(
              active.city!.name,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 10.5,
                color: AppColor.lightTextTertiary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPeerCirclesCard(BuildContext context) {
    final profile = widget.profile;
    if (profile == null) return const SizedBox.shrink();

    final memberships = profile.circleMemberships;
    final hasActiveCircle = profile.activeCircle != null &&
        profile.activeCircle!.name.trim().isNotEmpty;
    final hasCircles = memberships.isNotEmpty || hasActiveCircle;

    if (widget.hideIfEmpty && !hasCircles) {
      return const SizedBox.shrink();
    }

    final totalCount = memberships.isNotEmpty
        ? memberships.length
        : (hasActiveCircle ? 1 : 0);
    final displayed = memberships.take(3).toList();
    final hasMore = totalCount > 3;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hub_outlined,
                size: 18,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'Joined Circles',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColor.lightTextPrimary,
                ),
              ),
              const Spacer(),
              if (totalCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColor.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$totalCount Circle${totalCount > 1 ? "s" : ""}',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColor.primaryBlue,
                      fontSize: 10.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (memberships.isNotEmpty) ...[
            ...displayed.map((m) => _buildMembershipRow(m)),
            if (hasMore)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+${totalCount - 3} more circle${totalCount - 3 > 1 ? "s" : ""}',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11,
                    color: AppColor.lightTextTertiary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ] else if (hasActiveCircle)
            _buildActiveCircleFallback(profile)
          else
            _buildEmptyState(context),
        ],
      ),
    );
  }
}
