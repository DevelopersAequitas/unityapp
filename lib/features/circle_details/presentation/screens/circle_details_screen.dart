import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circle_join/presentation/bloc/circle_join_bloc.dart';
import 'package:unity/features/circle_join/presentation/widgets/circle_join_dialog.dart';
import 'package:unity/features/circle_join/data/repositories_impl/circle_join_repository_impl.dart';
import 'package:unity/shared_widgets/marquee_text.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

import '../bloc/circle_details_bloc.dart';
import '../widgets/circle_hero_background.dart';
import '../widgets/circle_sticky_cta.dart';
import '../widgets/circle_about_section.dart';
import '../widgets/circle_description_section.dart';
import '../widgets/circle_logistics_section.dart';
import '../widgets/circle_leadership_section.dart';
import '../widgets/circle_peers_section.dart';
import '../../domain/entities/circle_details_entity.dart';

class CircleDetailsScreen extends StatelessWidget {
  final String circleId;
  final String? initialName;

  const CircleDetailsScreen({
    super.key,
    required this.circleId,
    this.initialName,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    final padding = (width < 360 ? 16.0 : (width > 840 ? 24.0 : 20.0)).clamp(
      16.0,
      24.0,
    );
    final heroLogoSize = (shortestSide * 0.22).clamp(64.0, 96.0);
    final avatarSize = (shortestSide * 0.14).clamp(40.0, 64.0);

    return BlocBuilder<CircleDetailsBloc, CircleDetailsState>(
      builder: (context, state) {
        if (state is CircleDetailsInitial || state is CircleDetailsLoading) {
          if (state is CircleDetailsInitial) {
            context.read<CircleDetailsBloc>().add(
              FetchCircleDetailsEvent(circleId),
            );
          }
          return Scaffold(
            backgroundColor: AppColor.backgroundSecondary,
            appBar: AppBar(
              backgroundColor: AppColor.buttonbackgroundcolor,
              elevation: 0,
              leading: const BackButton(color: Colors.white),
              title: MarqueeText(
                text: initialName ?? 'Circle Details',
                style: AppTypography.title.copyWith(color: Colors.white),
              ),
            ),
            body: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColor.buttonbackgroundcolor,
                ),
              ),
            ),
          );
        }

        if (state is CircleDetailsError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: ${state.message}'),
                  ElevatedButton(
                    onPressed: () => context.read<CircleDetailsBloc>().add(
                      FetchCircleDetailsEvent(circleId),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is CircleDetailsLoaded) {
          final circle = state.circle;
          final primary = _getBannerColor(circle.bannerColor);

          return Scaffold(
            backgroundColor: AppColor.backgroundSecondary,
            body: Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 240,
                      pinned: true,
                      stretch: true,
                      backgroundColor: primary,
                      elevation: 0,
                      leading: const BackButton(color: Colors.white),
                      title: MarqueeText(
                        text: circle.name,
                        style: AppTypography.title.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      flexibleSpace: FlexibleSpaceBar(
                        background: CircleHeroBackground(
                          circle: circle,
                          heroLogoSize: heroLogoSize,
                          padding: padding,
                        ),
                        stretchModes: const [
                          StretchMode.zoomBackground,
                          StretchMode.blurBackground,
                        ],
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAboutSection(circle: circle),
                            const SizedBox(height: 8),
                            CircleDescriptionSection(circle: circle),
                            const SizedBox(height: 8),
                            CircleLogisticsSection(circle: circle),
                            const SizedBox(height: 8),
                            CircleLeadershipSection(circle: circle),
                            const SizedBox(height: 8),
                            CirclePeersSection(
                              circle: circle,
                              members: state.members,
                              avatarSize: avatarSize,
                            ),
                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: CircleStickyCTA(
                    circle: circle,
                    hasPendingRequest: state.hasPendingRequest,
                    onJoinTap: () => _onJoinTap(context, circle),
                  ),
                ),
              ],
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Future<void> _onJoinTap(
    BuildContext context,
    CircleDetailsEntity circle,
  ) async {
    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer) {
      if (context.mounted) {
        await showSubscriptionBottomSheet(context);
      }
      return;
    }
    if (!context.mounted) return;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => BlocProvider(
        create: (context) =>
            CircleJoinBloc(CircleJoinRepositoryImpl(ApiService()))..add(
              FetchCategoriesEvent(
                circle.id,
                defaultSectorName: circle.categories.isNotEmpty
                    ? circle.categories.first.name
                    : null,
                defaultSectorId: circle.categories.isNotEmpty
                    ? circle.categories.first.id
                    : null,
              ),
            ),
        child: CircleJoinDialog(circleId: circle.id),
      ),
    );

    if (result == true) {
      if (!context.mounted) return;
      context.read<CircleDetailsBloc>().add(FetchCircleDetailsEvent(circle.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Circle join request submitted successfully.'),
        ),
      );
    }
  }

  Color _getBannerColor(String color) {
    switch (color) {
      case 'purple':
        return AppColor.buttonbackgroundcolor;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'dark':
        return Colors.grey.shade800;
      default:
        return AppColor.buttonbackgroundcolor;
    }
  }
}
