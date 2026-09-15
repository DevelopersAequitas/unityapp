import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/circle_join/presentation/pages/circle_join_screen.dart';
import 'package:unity/shared_widgets/marquee_text.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/screen/circle_group_chat_screen.dart';

import '../bloc/circle_details_bloc.dart';
import '../widgets/circle_hero_background.dart';
import '../widgets/circle_sticky_cta.dart';
import '../widgets/circle_about_section.dart';
import '../widgets/circle_description_section.dart';
import '../widgets/circle_logistics_section.dart';
import '../widgets/circle_leadership_section.dart';
import '../widgets/circle_peers_section.dart';
import '../widgets/circle_category_status_section.dart';
import '../widgets/circle_past_events_section.dart';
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
    final padding = (width < 360 ? 16.0 : (width > 840 ? 24.0 : 20.0)).clamp(
      16.0,
      24.0,
    );
    final avatarSize = (MediaQuery.of(context).size.shortestSide * 0.14).clamp(40.0, 64.0);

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
              backgroundColor: AppColor.backgroundSecondary,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: BackButton(color: AppColor.textPrimary),
              centerTitle: true,
              title: MarqueeText(
                text: initialName ?? 'Circle Details',
                style: AppTypography.title.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Center(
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
            backgroundColor: AppColor.backgroundSecondary,
            appBar: AppBar(
              backgroundColor: AppColor.backgroundSecondary,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: BackButton(color: AppColor.textPrimary),
              centerTitle: true,
              title: Text(
                'Error',
                style: AppTypography.title.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: ${state.message}', style: AppTypography.body),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<CircleDetailsBloc>().add(
                      FetchCircleDetailsEvent(circleId),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                    ),
                    child: const Text('Retry', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is CircleDetailsLoaded) {
          final circle = state.circle;

          return Scaffold(
            backgroundColor: AppColor.backgroundSecondary,
            appBar: AppBar(
              backgroundColor: AppColor.backgroundSecondary,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: BackButton(color: AppColor.textPrimary),
              centerTitle: true,
              title: Text(
                'Circle Details',
                style: AppTypography.title.copyWith(
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleHeroBackground(
                          circle: circle,
                          heroLogoSize: 64.0,
                          padding: padding,
                        ),
                        const SizedBox(height: 12),
                        CircleAboutSection(circle: circle),
                        const SizedBox(height: 12),
                        CircleDescriptionSection(circle: circle),
                        const SizedBox(height: 12),
                        CircleLogisticsSection(circle: circle),
                        if (state.closedCategories.isNotEmpty ||
                            state.openCategories.isNotEmpty ||
                            circle.isJoined) ...[
                          const SizedBox(height: 12),
                          CircleCategoryStatusSection(
                            circleName: circle.name,
                            circleId: circle.id,
                            closedCategories: state.closedCategories,
                            openCategories: state.openCategories,
                          ),
                        ],
                        const SizedBox(height: 12),
                        CircleLeadershipSection(
                          circle: circle,
                          members: state.members,
                        ),
                        const SizedBox(height: 12),
                        CirclePeersSection(
                          circle: circle,
                          members: state.members,
                          avatarSize: avatarSize,
                        ),
                        if (state.pastEvents.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          CirclePastEventsSection(
                            circle: circle,
                            pastEvents: state.pastEvents,
                          ),
                        ],
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: CircleStickyCTA(
                    circle: circle,
                    hasPendingRequest: state.hasPendingRequest,
                    onJoinTap: () => _onJoinTap(context, circle),
                    onMessageTap: () => _onMessageTap(context, circle),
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

  void _onMessageTap(BuildContext context, CircleDetailsEntity circle) {
    final circleModel = CircleModel(
      id: circle.id,
      name: circle.name,
      tagline: circle.tagline,
      bannerColor: circle.bannerColor,
      icon: circle.icon,
      memberCount: circle.memberCount,
      activityFrequency: circle.activityFrequency,
      description: circle.description,
      isJoined: circle.isJoined,
      type: circle.type,
      country: circle.country,
      industryTag: circle.industryTag,
      launchDate: circle.launchDate,
      meetingDate: circle.meetingDate,
      meetingRepeat: circle.meetingRepeat,
      cityState: circle.cityState,
      cityName: circle.cityState.split(',').first.trim(),
      founderName: circle.founderName,
      founderCity: circle.founderCity,
      founderCompany: circle.founderCompany,
      directorName: circle.directorName,
      directorCity: circle.directorCity,
      directorCompany: circle.directorCompany,
      industryDirectorName: circle.industryDirectorName,
      industryDirectorCity: circle.industryDirectorCity,
      industryDirectorCompany: circle.industryDirectorCompany,
      stage: circle.stage,
      ranking: circle.ranking,
      activities: const [],
      members: circle.members.map((m) => CircleMember(
        id: m.id,
        name: m.name,
        username: m.username,
        avatar: m.avatar,
        companyName: m.companyName,
        role: m.role,
        bio: m.bio,
      )).toList(),
      leaders: const [],
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CircleGroupChatScreen(circle: circleModel),
      ),
    );
  }

  Future<void> _onJoinTap(
    BuildContext context,
    CircleDetailsEntity circle,
  ) async {
    if (!context.mounted) return;
    final result = await Navigator.push<bool>(
      context,
      CircleJoinScreen.route(
        circleId: circle.id,
        defaultSectorName: circle.categories.isNotEmpty
            ? circle.categories.first.name
            : null,
        defaultSectorId: circle.categories.isNotEmpty
            ? circle.categories.first.id
            : null,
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
}

