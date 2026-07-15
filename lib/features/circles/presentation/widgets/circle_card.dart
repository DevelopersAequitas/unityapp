import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart'
    as migrated;
import '../../domain/entities/circle_entity.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart'
    as events_view;
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_dialog.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class CircleCard extends StatelessWidget {
  final CircleEntity circle;
  final bool isJoinedEffective;
  final bool isPending;
  final double Function(double) scaleFor;
  final VoidCallback onRefresh;

  const CircleCard({
    super.key,
    required this.circle,
    required this.isJoinedEffective,
    required this.isPending,
    required this.scaleFor,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(6),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isJoinedEffective
              ? () async {
                  // Navigate to details
                  await _navigateToDetails(context);
                  onRefresh();
                }
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please join the circle to view details.'),
                    ),
                  );
                },
          child: Padding(
            padding: EdgeInsets.all(scaleFor(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: scaleFor(56),
                      height: scaleFor(56),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(scaleFor(8)),
                        child: Image.asset(
                          'assets/circlelogo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    SizedBox(width: scaleFor(16)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  circle.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.title.bold.copyWith(
                                    color: AppColor.textHeading,
                                    fontSize: scaleFor(17),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (circle.activityFrequency.isNotEmpty)
                            Row(
                              children: [
                                const Icon(
                                  Icons.event_repeat_rounded,
                                  size: 14,
                                  color: AppColor.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${_capitalize(circle.activityFrequency)} ',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColor.textSecondary,
                                      fontSize: scaleFor(13),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMiniInfoTag(
                        circle.type.isNotEmpty
                            ? _capitalize(circle.type)
                            : 'Active',
                        AppColor.primary.withValues(alpha: 0.1),
                        AppColor.primary,
                        scaleFor,
                      ),
                      const SizedBox(width: 8),
                      _buildMiniInfoTag(
                        circle.founderName.isNotEmpty
                            ? 'Founder: ${circle.founderName}'
                            : 'Unity Circle',
                        Colors.grey.shade100,
                        AppColor.textSecondary,
                        scaleFor,
                      ),
                      if (circle.ranking.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildMiniInfoTag(
                          circle.ranking,
                          const Color(0xFFFEF3C7),
                          const Color(0xFF92400E),
                          scaleFor,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: scaleFor(16)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isJoinedEffective) ...[
                            _buildStatusLabel(
                              'Joined',
                              const Color(0xFFDCFCE7),
                              const Color(0xFF166534),
                              Icons.check_circle_rounded,
                              scaleFor,
                            ),
                            if (circle.liveEventsCount > 0)
                              _buildClickableEventBadge(
                                context,
                                label: '${circle.liveEventsCount} Live',
                                bgColor: const Color(0xFFFEE2E2),
                                textColor: const Color(0xFF991B1B),
                                iconColor: const Color(0xFFEF4444),
                                icon: Icons.play_circle_fill_rounded,
                                scaleFor: scaleFor,
                              ),
                            if (circle.todayEventsCount > 0)
                              _buildClickableEventBadge(
                                context,
                                label: '${circle.todayEventsCount} Today',
                                bgColor: const Color(0xFFFFF7ED),
                                textColor: const Color(0xFFB45309),
                                iconColor: const Color(0xFFD97706),
                                icon: Icons.today_rounded,
                                scaleFor: scaleFor,
                              ),
                            if (circle.upcomingEventsCount > 0)
                              _buildClickableEventBadge(
                                context,
                                label: '${circle.upcomingEventsCount} Upcoming',
                                bgColor: const Color(0xFFE0E7FF),
                                textColor: const Color(0xFF3730A3),
                                iconColor: const Color(0xFF4F46E5),
                                icon: Icons.calendar_month_rounded,
                                scaleFor: scaleFor,
                              ),
                          ] else if (isPending)
                            _buildStatusLabel(
                              'PENDING',
                              AppColor.warning.withValues(alpha: 0.1),
                              AppColor.warning,
                              Icons.access_time_filled_rounded,
                              scaleFor,
                            )
                          else
                            _buildStatusLabel(
                              'Join Now',
                              AppColor.primary.withValues(alpha: 0.1),
                              AppColor.primary,
                              Icons.star_rounded,
                              scaleFor,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isJoinedEffective)
                      PrimaryPillButton(
                        onPressed: () =>
                            _navigateToDetails(context).then((_) => onRefresh()),
                        label: 'View Circle',
                        textStyle: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: scaleFor(12),
                        ),
                      )
                    else if (isPending)
                      PrimaryPillButton(
                        onPressed: null,
                        label: 'Pending',
                        textStyle: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: scaleFor(12),
                        ),
                      )
                    else
                      PrimaryPillButton(
                        onPressed: () => _triggerJoinFlow(context),
                        label: 'Join Now',
                        textStyle: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: scaleFor(12),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToDetails(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          final repository = CircleDetailsRepositoryImpl(
            CircleDetailsRemoteDataSourceImpl(ApiService()),
          );
          return BlocProvider(
            create: (context) => CircleDetailsBloc(
              getCircleDetailsUseCase: GetCircleDetailsUseCase(repository),
              getCircleMembersUseCase: GetCircleMembersUseCase(repository),
              checkJoinRequestUseCase: CheckJoinRequestUseCase(repository),
            ),
            child: migrated.CircleDetailsScreen(
              circleId: circle.id,
              initialName: circle.name,
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusLabel(
    String label,
    Color bgColor,
    Color textColor,
    IconData icon,
    double Function(double) scaleFor,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        // horizontal: scaleFor(10),
        vertical: scaleFor(6),
      ),
      // decoration: BoxDecoration(
      //   color: bgColor,
      //   borderRadius: BorderRadius.circular(8),
      // ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: scaleFor(11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniInfoTag(
    String text,
    Color bgColor,
    Color textColor,
    double Function(double) scaleFor,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(10),
        vertical: scaleFor(4),
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTypography.captionSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: scaleFor(11),
        ),
      ),
    );
  }

  Widget _buildClickableEventBadge(
    BuildContext context, {
    required String label,
    required Color bgColor,
    required Color textColor,
    required Color iconColor,
    required IconData icon,
    required double Function(double) scaleFor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => events_view.EventsScreen(
                filterCircleId: circle.id,
                filterCircleName: circle.name,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(10),
            vertical: scaleFor(6),
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 14),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: scaleFor(11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  Future<void> _triggerJoinFlow(BuildContext context) async {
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

    if (result == true) {
      onRefresh();
    }
  }
}
