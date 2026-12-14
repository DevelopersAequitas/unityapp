import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/app_config_service.dart';
import '../../../../core/services/app_navigation_service.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_state.dart';

class CircleDirectoryCard extends StatelessWidget {
  const CircleDirectoryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final badge = AppConfigService.instance.circleDirectoryBadge;

    return BlocBuilder<CirclesBloc, CirclesState>(
      builder: (context, state) {
        final hasCircle = state.myCircles.isNotEmpty;
        final circle = hasCircle ? state.myCircles.first : null;
        final isLoading =
            !hasCircle &&
            (state.status == CirclesStatus.initial ||
                state.status == CirclesStatus.loading);
        final title = hasCircle
            ? (circle?.name ?? 'My Circle')
            : isLoading
                ? 'Loading your circles…'
                : 'Explore Circles';
        final subtitle = hasCircle
            ? '${circle?.membersCount ?? 0} Peers'
            : isLoading
                ? 'Checking your joined circles'
                : 'Tap to join a circle';

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            image: const DecorationImage(
              image: AssetImage('assets/images/circle_dir_bg.jpg'),
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
            border: Border.all(
              color: const Color(0xFF60A5FA).withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E3A8A).withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _openFirstJoinedCircle(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF0D1B3E).withValues(alpha: 0.94),
                      const Color(0xFF0D1B3E).withValues(alpha: 0.65),
                      const Color(0xFF0D1B3E).withValues(alpha: 0.15),
                    ],
                    stops: const [0.0, 0.50, 1.0],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.all(3.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                              width: 0.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_outward_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openFirstJoinedCircle(BuildContext context) async {
    final circlesBloc = context.read<CirclesBloc>();
    var state = circlesBloc.state;

    if (state.myCircles.isEmpty &&
        (state.status == CirclesStatus.initial ||
            state.status == CirclesStatus.loading)) {
      state = await circlesBloc.stream
          .firstWhere(
            (next) =>
                next.myCircles.isNotEmpty ||
                next.status == CirclesStatus.success ||
                next.status == CirclesStatus.error,
          )
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () => circlesBloc.state,
          );
    }

    if (!context.mounted) return;

    if (state.myCircles.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.circleDetails,
        arguments: state.myCircles.first,
      );
      return;
    }

    AppNavigationService.instance.switchTab(3, circlesSubTab: 1);
  }
}
